import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../models/order.dart';
import '../widgets/price_widgets.dart';

class OrderConfirmationScreen extends StatelessWidget {
  const OrderConfirmationScreen({super.key, required this.order});
  final Order order;

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    final buy = order.side == OrderSide.buy;
    final t = order.time;
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(t.day)}/${two(t.month)}/${t.year} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}';

    return Scaffold(
      appBar: AppBar(title: const Text('Order placed'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.check_circle, size: 64, color: buy ? kUp : kDown),
          const SizedBox(height: 12),
          Text(
            '${buy ? 'Bought' : 'Sold'} ${order.qty} ${order.symbol}',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 24),
          _row('Order ID', order.id),
          _row('Side', buy ? 'BUY' : 'SELL'),
          _row('Quantity', '${order.qty}'),
          _row('Executed price', Money.format(order.pricePaise)),
          _row('Order value', Money.format(order.valuePaise)),
          _row('Time', time),
          const Divider(height: 32),
          _row('Wallet balance', Money.format(portfolio.balancePaise)),
          _row('Now holding', '${portfolio.heldQty(order.symbol)} ${order.symbol}'),
          const SizedBox(height: 32),
          FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Done')),
        ],
      ),
    );
  }

  Widget _row(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(children: [Expanded(child: Text(k)), Text(v, style: const TextStyle(fontWeight: FontWeight.w600))]),
      );
}
