enum OrderSide { buy, sell }

/// An executed simulated market order.
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.qty,
    required this.pricePaise,
    required this.time,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int qty;

  /// Execution price = LTP at the moment of submission.
  final int pricePaise;
  final DateTime time;

  int get valuePaise => pricePaise * qty;

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'qty': qty,
        'price': pricePaise,
        'time': time.toIso8601String(),
      };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
        id: j['id'] as String,
        symbol: j['symbol'] as String,
        side: OrderSide.values.byName(j['side'] as String),
        qty: j['qty'] as int,
        pricePaise: j['price'] as int,
        time: DateTime.parse(j['time'] as String),
      );
}
