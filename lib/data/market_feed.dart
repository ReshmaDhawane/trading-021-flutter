import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../models/quote.dart';
import 'stocks.dart';

/// Mock market-data feed. It is the single source of price data in the app.
///
/// Design:
/// * One [ValueNotifier<Quote>] per symbol. Widgets listen only to the
///   symbols they show, so a tick for TCS rebuilds only TCS cells.
/// * A single periodic timer emits ticks. Each timer event updates a batch of
///   symbols so that the overall rate is `ticksPerSecondPerStock * 10`.
/// * Prices move in a bounded random walk on the NSE tick size (5 paise)
///   and are clamped to +/-10% of previous close (a simple circuit band).
class MarketFeed {
  MarketFeed({double ticksPerSecondPerStock = 2, int? seed})
      : _rng = Random(seed),
        _ticksPerSecondPerStock = ticksPerSecondPerStock {
    for (final s in kStocks) {
      _notifiers[s.symbol] = ValueNotifier<Quote>(
        Quote(symbol: s.symbol, ltp: s.startPaise, prevClose: s.startPaise, seq: 0),
      );
    }
  }

  static const int tickSizePaise = 5;

  /// How often the timer fires. Several symbols can be updated per event.
  static const Duration _frame = Duration(milliseconds: 50);

  final Random _rng;
  final Map<String, ValueNotifier<Quote>> _notifiers = {};
  Timer? _timer;
  double _ticksPerSecondPerStock;
  double _carry = 0;

  /// Configurable tick rate (debug setting). 0 pauses the feed.
  final ValueNotifier<double> rate = ValueNotifier<double>(2);

  double get ticksPerSecondPerStock => _ticksPerSecondPerStock;

  set ticksPerSecondPerStock(double value) {
    _ticksPerSecondPerStock = value.clamp(0, 50).toDouble();
    rate.value = _ticksPerSecondPerStock;
  }

  /// Listenable for one symbol. Throws for unknown symbols so bugs surface early.
  ValueListenable<Quote> quote(String symbol) {
    final n = _notifiers[symbol];
    if (n == null) throw ArgumentError('Unknown symbol: $symbol');
    return n;
  }

  /// Current quote snapshot (used at order submit time).
  Quote snapshot(String symbol) => quote(symbol).value;

  Iterable<String> get symbols => _notifiers.keys;

  void start() {
    rate.value = _ticksPerSecondPerStock;
    _timer ??= Timer.periodic(_frame, (_) => _onFrame());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  bool get isRunning => _timer != null;

  void _onFrame() {
    // Number of ticks to emit this frame across all symbols.
    final perFrame = _ticksPerSecondPerStock * _notifiers.length * _frame.inMilliseconds / 1000;
    _carry += perFrame;
    var count = _carry.floor();
    _carry -= count;
    if (count <= 0) return;
    final keys = _notifiers.keys.toList(growable: false);
    while (count-- > 0) {
      tick(keys[_rng.nextInt(keys.length)]);
    }
  }

  /// Emits one tick for [symbol]. Public so tests can drive the feed deterministically.
  void tick(String symbol, {int? steps}) {
    final n = _notifiers[symbol]!;
    final q = n.value;
    // Move 1-4 tick sizes up or down, with a slight pull back toward prevClose.
    final drift = q.ltp > q.prevClose ? -0.05 : 0.05;
    final dir = (_rng.nextDouble() - 0.5 + drift) >= 0 ? 1 : -1;
    final s = steps ?? dir * (1 + _rng.nextInt(4));
    final band = q.prevClose ~/ 10;
    final next = (q.ltp + s * tickSizePaise).clamp(q.prevClose - band, q.prevClose + band).toInt();
    n.value = q.next(next);
  }

  void dispose() {
    stop();
    for (final n in _notifiers.values) {
      n.dispose();
    }
    rate.dispose();
  }
}
