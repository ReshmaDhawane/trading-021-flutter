import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../widgets/price_widgets.dart';
import 'order_ticket_screen.dart';

/// Live market overview for all 10 stocks.
class MarketScreen extends StatelessWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    final symbols = feed.symbols.toList(growable: false);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Market'),
        actions: [
          ValueListenableBuilder<double>(
            valueListenable: feed.rate,
            builder: (context, r, _) => Center(
              child: Text('${r.toStringAsFixed(r < 1 ? 1 : 0)}/s per stock',
                  style: Theme.of(context).textTheme.labelSmall),
            ),
          ),
          IconButton(
            tooltip: 'Feed settings',
            icon: const Icon(Icons.tune),
            onPressed: () => showModalBottomSheet<void>(context: context, builder: (_) => const FeedSettingsSheet()),
          ),
        ],
      ),
      body: ListView.separated(
        itemCount: symbols.length,
        separatorBuilder: (_, __) => const Divider(height: 1),
        itemBuilder: (context, i) => QuoteRow(
          key: ValueKey(symbols[i]),
          symbol: symbols[i],
          onTap: () => OrderTicketScreen.open(context, symbols[i]),
        ),
      ),
    );
  }
}

/// Debug setting: tick rate per stock (x10 stocks = overall rate).
class FeedSettingsSheet extends StatelessWidget {
  const FeedSettingsSheet({super.key});

  static const _presets = <String, double>{'Pause': 0, 'Calm 1/s': 1, 'Normal 2/s': 2, 'Busy 5/s': 5, 'Stress 20/s': 20};

  @override
  Widget build(BuildContext context) {
    final feed = AppScope.of(context).feed;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: ValueListenableBuilder<double>(
          valueListenable: feed.rate,
          builder: (context, rate, _) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Mock feed tick rate', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text('${rate.toStringAsFixed(1)} ticks/sec per stock  •  ${(rate * 10).toStringAsFixed(0)} ticks/sec overall'),
              Slider(
                value: rate,
                min: 0,
                max: 50,
                divisions: 100,
                label: rate.toStringAsFixed(1),
                onChanged: (v) => feed.ticksPerSecondPerStock = v,
              ),
              Wrap(
                spacing: 8,
                children: [
                  for (final e in _presets.entries)
                    ChoiceChip(
                      label: Text(e.key),
                      selected: rate == e.value,
                      onSelected: (_) => feed.ticksPerSecondPerStock = e.value,
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
