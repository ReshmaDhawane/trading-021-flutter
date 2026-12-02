import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../models/holding.dart';
import '../../models/order.dart';
import '../../state/portfolio_store.dart';
import '../widgets/price_widgets.dart';
import 'order_ticket_screen.dart';

enum HoldingSort { pnl, symbol, value }

/// Portfolio totals. Computed from the same rows, so the summary always equals
/// the sum of the rows.
class PortfolioTotals {
  const PortfolioTotals(this.invested, this.current);
  final int invested;
  final int current;
  int get pnl => current - invested;

  static PortfolioTotals of(Iterable<Holding> holdings, int Function(String symbol) ltp) {
    var invested = 0, current = 0;
    for (final h in holdings) {
      invested += h.investedPaise;
      current += h.currentValue(ltp(h.symbol));
    }
    return PortfolioTotals(invested, current);
  }
}

/// Sorts holdings. Ties break by symbol so the order is stable while prices move.
List<Holding> sortHoldings(List<Holding> list, HoldingSort sort, bool descending, int Function(String) ltp) {
  int key(Holding a, Holding b) {
    switch (sort) {
      case HoldingSort.pnl:
        return a.pnl(ltp(a.symbol)).compareTo(b.pnl(ltp(b.symbol)));
      case HoldingSort.value:
        return a.currentValue(ltp(a.symbol)).compareTo(b.currentValue(ltp(b.symbol)));
      case HoldingSort.symbol:
        return a.symbol.compareTo(b.symbol);
    }
  }

  final out = [...list]
    ..sort((a, b) {
      final c = descending ? key(b, a) : key(a, b);
      return c != 0 ? c : a.symbol.compareTo(b.symbol);
    });
  return out;
}

class HoldingsScreen extends StatefulWidget {
  const HoldingsScreen({super.key});

  @override
  State<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends State<HoldingsScreen> {
  HoldingSort _sort = HoldingSort.pnl;
  bool _desc = true;
  List<String> _order = const [];
  final List<ValueListenable<dynamic>> _listening = [];
  Timer? _resortTimer;
  PortfolioStore? _portfolio;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final p = AppScope.of(context).portfolio;
    if (!identical(p, _portfolio)) {
      _portfolio?.removeListener(_onPortfolio);
      _portfolio = p..addListener(_onPortfolio);
      _subscribe();
      _order = _sorted(); // first build: no setState needed
    }
  }

  int _ltp(String s) => AppScope.of(context).feed.snapshot(s).ltp;

  /// Holdings changed (order placed): re-subscribe to the held symbols' ticks.
  void _onPortfolio() {
    _subscribe();
    _resort(force: true);
  }

  void _subscribe() {
    for (final l in _listening) {
      l.removeListener(_scheduleResort);
    }
    _listening.clear();
    final feed = AppScope.of(context).feed;
    for (final h in _portfolio!.holdings) {
      final l = feed.quote(h.symbol);
      l.addListener(_scheduleResort);
      _listening.add(l);
    }
  }

  List<String> _sorted() =>
      sortHoldings(_portfolio!.holdings, _sort, _desc, _ltp).map((h) => h.symbol).toList(growable: false);

  /// Ticks can arrive hundreds of times per second; re-sort at most ~4x/sec
  /// so rows don't jump around unreadably and we don't rebuild the list per tick.
  void _scheduleResort() {
    if (_sort == HoldingSort.symbol) return; // price-independent
    _resortTimer ??= Timer(const Duration(milliseconds: 250), () {
      _resortTimer = null;
      if (mounted) _resort();
    });
  }

  void _resort({bool force = false}) {
    final next = _sorted();
    if (force || !listEquals(next, _order)) {
      setState(() => _order = next);
    }
  }

  @override
  void dispose() {
    _resortTimer?.cancel();
    for (final l in _listening) {
      l.removeListener(_scheduleResort);
    }
    _portfolio?.removeListener(_onPortfolio);
    super.dispose();
  }

  void _setSort(HoldingSort s) {
    setState(() {
      if (s == _sort) {
        _desc = !_desc;
      } else {
        _sort = s;
        _desc = s != HoldingSort.symbol; // P&L and value default to high→low; symbol A→Z
      }
    });
    _resort(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final portfolio = _portfolio!;
    final feed = AppScope.of(context).feed;
    final holdings = portfolio.holdings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Holdings'),
        actions: [
          PopupMenuButton<HoldingSort>(
            tooltip: 'Sort',
            icon: const Icon(Icons.sort),
            onSelected: _setSort,
            itemBuilder: (_) => [
              for (final s in HoldingSort.values)
                CheckedPopupMenuItem(
                  value: s,
                  checked: s == _sort,
                  child: Text('${_label(s)}${s == _sort ? (_desc ? '  ↓' : '  ↑') : ''}'),
                ),
            ],
          ),
        ],
      ),
      body: holdings.isEmpty
          ? const EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              title: 'No holdings yet',
              message: 'Buy a stock from the Market or a watchlist and it will show up here.',
            )
          : Column(
              children: [
                // Summary listens to every held symbol + the portfolio.
                ListenableBuilder(
                  listenable: Listenable.merge([portfolio, ...holdings.map((h) => feed.quote(h.symbol))]),
                  builder: (context, _) => _Summary(
                    totals: PortfolioTotals.of(portfolio.holdings, _ltp),
                    balance: portfolio.balancePaise,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Text('Sorted by ${_label(_sort)} ${_desc ? '(high → low)' : '(low → high)'}',
                      style: Theme.of(context).textTheme.labelSmall),
                ),
                Expanded(
                  child: ListView.separated(
                    itemCount: _order.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, i) {
                      final h = portfolio.holding(_order[i]);
                      if (h == null) return const SizedBox.shrink();
                      return _HoldingRow(key: ValueKey(h.symbol), holding: h);
                    },
                  ),
                ),
              ],
            ),
    );
  }

  String _label(HoldingSort s) => switch (s) {
        HoldingSort.pnl => 'P&L',
        HoldingSort.symbol => 'Symbol',
        HoldingSort.value => 'Current value',
      };
}

class _Summary extends StatelessWidget {
  const _Summary({required this.totals, required this.balance});
  final PortfolioTotals totals;
  final int balance;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Widget cell(String k, String v, {Color? color}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(k, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
              const SizedBox(height: 2),
              Text(v, style: TextStyle(fontWeight: FontWeight.w700, color: color)),
            ],
          ),
        );
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(children: [
              cell('Invested', Money.format(totals.invested)),
              cell('Current value', Money.format(totals.current)),
            ]),
            const SizedBox(height: 10),
            Row(children: [
              cell(
                'Total P&L',
                '${Money.format(totals.pnl, signed: true)} (${Money.percent(totals.pnl, totals.invested)})',
                color: pnlColor(totals.pnl, context),
              ),
              cell('Wallet balance', Money.format(balance)),
            ]),
          ],
        ),
      ),
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding});
  final Holding holding;

  @override
  Widget build(BuildContext context) {
    final h = holding;
    final muted = TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant);
    return RepaintBoundary(
      child: InkWell(
        onTap: () => OrderTicketScreen.open(context, h.symbol, side: OrderSide.sell),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: QuoteBuilder(
            symbol: h.symbol,
            builder: (context, q) {
              final pnl = h.pnl(q.ltp);
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(h.symbol, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                        const SizedBox(height: 2),
                        Text('${h.qty} shares • Avg ${Money.price(h.avgCostPaise)}', style: muted),
                        Text('LTP ${Money.price(q.ltp)}', style: muted),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(Money.format(h.currentValue(q.ltp)), style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text(
                        '${Money.format(pnl, signed: true)} (${Money.percent(pnl, h.investedPaise)})',
                        style: TextStyle(fontSize: 12, color: pnlColor(pnl, context)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
