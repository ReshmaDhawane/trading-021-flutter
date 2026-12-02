import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../models/order.dart';
import '../widgets/price_widgets.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final portfolio = AppScope.of(context).portfolio;
    return ListenableBuilder(
      listenable: portfolio,
      builder: (context, _) {
        final orders = portfolio.orders;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Orders'),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(28),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text('Wallet balance: ${Money.format(portfolio.balancePaise)}'),
              ),
            ),
          ),
          body: orders.isEmpty
              ? const EmptyState(icon: Icons.receipt_long_outlined, title: 'No orders yet')
              : ListView.separated(
                  itemCount: orders.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final o = orders[i];
                    final buy = o.side == OrderSide.buy;
                    final t = o.time;
                    String two(int n) => n.toString().padLeft(2, '0');
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (buy ? kUp : kDown).withAlpha(40),
                        child: Text(buy ? 'B' : 'S', style: TextStyle(color: buy ? kUp : kDown)),
                      ),
                      title: Text('${buy ? 'BUY' : 'SELL'} ${o.qty} ${o.symbol}'),
                      subtitle: Text('@ ${Money.price(o.pricePaise)} • ${two(t.day)}/${two(t.month)} ${two(t.hour)}:${two(t.minute)}:${two(t.second)}'),
                      trailing: Text(Money.format(o.valuePaise), style: const TextStyle(fontWeight: FontWeight.w600)),
                    );
                  },
                ),
        );
      },
    );
  }
}
