import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app_scope.dart';
import '../../core/money.dart';
import '../../data/stocks.dart';
import '../../models/order.dart';
import '../../state/portfolio_store.dart';
import '../widgets/price_widgets.dart';
import 'order_confirmation_screen.dart';

/// Buy/Sell market order ticket. LTP and order value update live; the order
/// executes at the LTP at the exact moment Submit is pressed.
class OrderTicketScreen extends StatefulWidget {
  const OrderTicketScreen({super.key, required this.symbol, this.initialSide = OrderSide.buy});
  final String symbol;
  final OrderSide initialSide;

  static Future<void> open(BuildContext context, String symbol, {OrderSide side = OrderSide.buy}) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => OrderTicketScreen(symbol: symbol, initialSide: side)),
    );
  }

  @override
  State<OrderTicketScreen> createState() => _OrderTicketScreenState();
}

class _OrderTicketScreenState extends State<OrderTicketScreen> {
  late OrderSide _side = widget.initialSide;
  final _qtyCtrl = TextEditingController(text: '1');
  bool _touched = false;
  bool _submitting = false;
  String? _submitError;

  @override
  void dispose() {
    _qtyCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(PortfolioStore portfolio) async {
    final parsed = PortfolioStore.parseQty(_qtyCtrl.text);
    setState(() => _touched = true);
    if (parsed.qty == null) return;
    setState(() {
      _submitting = true;
      _submitError = null;
    });
    final result = await portfolio.placeMarketOrder(widget.symbol, _side, parsed.qty!);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (result.isOk) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(builder: (_) => OrderConfirmationScreen(order: result.order!)),
      );
    } else {
      setState(() => _submitError = result.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final portfolio = scope.portfolio;
    final info = kStockBySymbol[widget.symbol];
    final sideColor = _side == OrderSide.buy ? kUp : kDown;

    return Scaffold(
      appBar: AppBar(title: Text(widget.symbol)),
      body: ListenableBuilder(
        listenable: portfolio,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (info != null) Text(info.name, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 8),
            Row(
              children: [
                FlashingPrice(symbol: widget.symbol, style: Theme.of(context).textTheme.headlineSmall),
                const SizedBox(width: 8),
                ChangeText(symbol: widget.symbol, fontSize: 14),
              ],
            ),
            const SizedBox(height: 20),
            SegmentedButton<OrderSide>(
              segments: const [
                ButtonSegment(value: OrderSide.buy, label: Text('BUY')),
                ButtonSegment(value: OrderSide.sell, label: Text('SELL')),
              ],
              selected: {_side},
              onSelectionChanged: (s) => setState(() {
                _side = s.first;
                _submitError = null;
              }),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              // Still validate in parseQty: paste or hardware keyboards can
              // bypass formatters, and the message tells the user what's wrong.
              inputFormatters: [LengthLimitingTextInputFormatter(9)],
              decoration: const InputDecoration(labelText: 'Quantity (shares)', border: OutlineInputBorder()),
              onChanged: (_) => setState(() {
                _touched = true;
                _submitError = null;
              }),
            ),
            const SizedBox(height: 16),
            // Only this block rebuilds on every tick.
            QuoteBuilder(
              symbol: widget.symbol,
              builder: (context, q) {
                final parsed = PortfolioStore.parseQty(_qtyCtrl.text);
                final qty = parsed.qty;
                final value = qty == null ? null : qty * q.ltp;
                final error = parsed.error ?? portfolio.validate(_side, widget.symbol, qty!, q.ltp);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _kv(context, 'Market price (LTP)', Money.format(q.ltp)),
                    _kv(context, 'Order value', value == null ? '—' : Money.format(value)),
                    _kv(context, 'Available balance', Money.format(portfolio.balancePaise)),
                    _kv(context, 'Held quantity', '${portfolio.heldQty(widget.symbol)}'),
                    if (_touched && error != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(error, style: const TextStyle(color: kDown)),
                      ),
                    if (_submitError != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(_submitError!, style: const TextStyle(color: kDown)),
                      ),
                    const SizedBox(height: 24),
                    FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: sideColor, minimumSize: const Size.fromHeight(48)),
                      onPressed: (error != null || _submitting) ? null : () => _submit(portfolio),
                      child: _submitting
                          ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                          : Text('${_side == OrderSide.buy ? 'BUY' : 'SELL'} at market'),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Market order. It fills at the price at the moment you submit, which may differ slightly from the price shown.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _kv(BuildContext context, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(child: Text(k, style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant))),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      );
}
