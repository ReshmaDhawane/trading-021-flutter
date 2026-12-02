import 'package:flutter/foundation.dart';

import '../core/money.dart';
import '../core/storage.dart';
import '../data/market_feed.dart';
import '../models/holding.dart';
import '../models/order.dart';

/// Result of an order attempt.
class OrderResult {
  const OrderResult.ok(this.order) : error = null;
  const OrderResult.fail(this.error) : order = null;
  final Order? order;
  final String? error;
  bool get isOk => order != null;
}

/// Wallet, holdings and order history. Every mutation is persisted.
class PortfolioStore extends ChangeNotifier {
  PortfolioStore(this._store, this._feed);

  static const int startingBalancePaise = 1000000 * 100; // ₹10,00,000
  static const int maxQty = 100000;
  static const _kWallet = 'wallet.v1';
  static const _kHoldings = 'holdings.v1';
  static const _kOrders = 'orders.v1';

  final KeyValueStore _store;
  final MarketFeed _feed;

  int _balance = startingBalancePaise;
  final Map<String, Holding> _holdings = {};
  final List<Order> _orders = [];
  int _seq = 0;
  bool _busy = false;

  int get balancePaise => _balance;
  List<Holding> get holdings => _holdings.values.toList(growable: false);
  Holding? holding(String symbol) => _holdings[symbol];
  int heldQty(String symbol) => _holdings[symbol]?.qty ?? 0;

  /// Newest first.
  List<Order> get orders => List.unmodifiable(_orders.reversed);

  Future<void> load() async {
    final w = await readJson(_store, _kWallet);
    if (w is Map && w['balance'] is int) _balance = w['balance'] as int;

    _holdings.clear();
    final h = await readJson(_store, _kHoldings);
    if (h is List) {
      for (final item in h) {
        try {
          final x = Holding.fromJson((item as Map).cast<String, dynamic>());
          if (x.qty > 0) _holdings[x.symbol] = x;
        } catch (_) {}
      }
    }

    _orders.clear();
    final o = await readJson(_store, _kOrders);
    if (o is List) {
      for (final item in o) {
        try {
          _orders.add(Order.fromJson((item as Map).cast<String, dynamic>()));
        } catch (_) {}
      }
    }
    notifyListeners();
  }

  Future<void> _save() async {
    await writeJson(_store, _kWallet, {'balance': _balance});
    await writeJson(_store, _kHoldings, _holdings.values.map((h) => h.toJson()).toList());
    await writeJson(_store, _kOrders, _orders.map((o) => o.toJson()).toList());
  }

  /// Parses user input. Only whole positive numbers are valid.
  static ({int? qty, String? error}) parseQty(String raw) {
    final t = raw.trim();
    if (t.isEmpty) return (qty: null, error: 'Enter a quantity');
    if (t.startsWith('-')) return (qty: null, error: 'Quantity cannot be negative');
    if (t.contains('.') || t.contains(',')) return (qty: null, error: 'Quantity must be a whole number');
    final q = int.tryParse(t);
    if (q == null) return (qty: null, error: 'Enter a valid number');
    if (q <= 0) return (qty: null, error: 'Quantity must be at least 1');
    if (q > maxQty) return (qty: null, error: 'Max ${Money.price(maxQty * 100).split('.').first} shares per order');
    return (qty: q, error: null);
  }

  /// Validation for a given side/qty at a given price. Returns null when valid.
  String? validate(OrderSide side, String symbol, int qty, int pricePaise) {
    if (qty <= 0) return 'Quantity must be at least 1';
    if (side == OrderSide.buy) {
      final value = qty * pricePaise;
      if (value > _balance) {
        return 'Insufficient balance: need ${Money.format(value)}, available ${Money.format(_balance)}';
      }
    } else {
      final held = heldQty(symbol);
      if (held == 0) return 'You do not hold $symbol';
      if (qty > held) return 'You hold only $held shares of $symbol';
    }
    return null;
  }

  /// Executes a market order at the LTP at this exact moment.
  Future<OrderResult> placeMarketOrder(String symbol, OrderSide side, int qty) async {
    if (_busy) return const OrderResult.fail('Another order is being placed');
    _busy = true;
    try {
      final ltp = _feed.snapshot(symbol).ltp; // price at submission time
      final err = validate(side, symbol, qty, ltp);
      if (err != null) return OrderResult.fail(err);

      final value = qty * ltp;
      final existing = _holdings[symbol];
      if (side == OrderSide.buy) {
        _balance -= value;
        _holdings[symbol] = existing == null
            ? Holding(symbol: symbol, qty: qty, investedPaise: value)
            : existing.copyWith(qty: existing.qty + qty, investedPaise: existing.investedPaise + value);
      } else {
        _balance += value;
        final h = existing!;
        final remaining = h.qty - qty;
        if (remaining == 0) {
          _holdings.remove(symbol);
        } else {
          // Reduce cost basis proportionally so average cost stays the same.
          final costRemoved = Money.mulDivRound(h.investedPaise, qty, h.qty);
          _holdings[symbol] = h.copyWith(qty: remaining, investedPaise: h.investedPaise - costRemoved);
        }
      }

      final order = Order(
        id: 'ORD${DateTime.now().millisecondsSinceEpoch}${_seq++}',
        symbol: symbol,
        side: side,
        qty: qty,
        pricePaise: ltp,
        time: DateTime.now(),
      );
      _orders.add(order);
      await _save();
      notifyListeners();
      return OrderResult.ok(order);
    } finally {
      _busy = false;
    }
  }
}
