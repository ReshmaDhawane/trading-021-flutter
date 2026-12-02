import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../models/quote.dart';

const Color kUp = Color(0xFF1B9E4B);
const Color kDown = Color(0xFFD93A3A);

Color pnlColor(int value, BuildContext context) =>
    value > 0 ? kUp : (value < 0 ? kDown : Theme.of(context).colorScheme.onSurfaceVariant);

/// Rebuilds only when [symbol]'s quote changes.
class QuoteBuilder extends StatelessWidget {
  const QuoteBuilder({super.key, required this.symbol, required this.builder});
  final String symbol;
  final Widget Function(BuildContext context, Quote quote) builder;

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return ValueListenableBuilder<Quote>(
      valueListenable: feed.quote(symbol),
      builder: (context, q, _) => builder(context, q),
    );
  }
}

/// LTP text that briefly flashes green on an up-tick and red on a down-tick.
///
/// The tick listener is attached in [didChangeDependencies] (not in build),
/// so starting the flash animation never happens during a build pass.
class FlashingPrice extends StatefulWidget {
  const FlashingPrice({super.key, required this.symbol, this.style});
  final String symbol;
  final TextStyle? style;

  @override
  State<FlashingPrice> createState() => _FlashingPriceState();
}

class _FlashingPriceState extends State<FlashingPrice> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
  ValueListenable<Quote>? _source;
  int? _last;
  Color _flash = Colors.transparent;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attach();
  }

  @override
  void didUpdateWidget(covariant FlashingPrice oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.symbol != widget.symbol) _attach();
  }

  void _attach() {
    final next = AppScope.of(context).feed.quote(widget.symbol);
    if (identical(next, _source)) return;
    _source?.removeListener(_onTick);
    _source = next..addListener(_onTick);
    _last = next.value.ltp;
  }

  void _onTick() {
    final ltp = _source!.value.ltp;
    final last = _last;
    _last = ltp;
    if (last == null || last == ltp) return;
    _flash = ltp > last ? kUp : kDown;
    _ctrl.forward(from: 0);
  }

  @override
  void dispose() {
    _source?.removeListener(_onTick);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = (widget.style ?? const TextStyle()).copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
      fontWeight: FontWeight.w600,
    );
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) => DecoratedBox(
        decoration: BoxDecoration(
          color: _flash.withAlpha(((1 - _ctrl.value) * 90).round()),
          borderRadius: BorderRadius.circular(4),
        ),
        child: child,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: QuoteBuilder(
          symbol: widget.symbol,
          builder: (context, q) => Text(Money.price(q.ltp), style: style),
        ),
      ),
    );
  }
}

/// "+12.35 (+0.52%)" coloured by direction vs previous close.
class ChangeText extends StatelessWidget {
  const ChangeText({super.key, required this.symbol, this.fontSize = 12});
  final String symbol;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return QuoteBuilder(
      symbol: symbol,
      builder: (context, q) => Text(
        '${Money.format(q.change, withSymbol: false, signed: true)} (${Money.percent(q.change, q.prevClose)})',
        style: TextStyle(
          fontSize: fontSize,
          color: pnlColor(q.change, context),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// A dense quote row used by Market and Watchlist screens.
class QuoteRow extends StatelessWidget {
  const QuoteRow({super.key, required this.symbol, this.onTap, this.trailing, this.leading});
  final String symbol;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Expanded(
                child: Text(symbol, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  FlashingPrice(symbol: symbol, style: const TextStyle(fontSize: 15)),
                  const SizedBox(height: 2),
                  ChangeText(symbol: symbol),
                ],
              ),
              if (trailing != null) ...[const SizedBox(width: 4), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, this.message, this.action});
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: cs.outline),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(message!, textAlign: TextAlign.center, style: TextStyle(color: cs.onSurfaceVariant)),
            ],
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}
