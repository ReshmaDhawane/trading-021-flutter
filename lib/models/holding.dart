import '../core/money.dart';

/// A position in one stock. [investedPaise] is the total cost of the shares
/// still held, so average cost = investedPaise / qty with no rounding drift.
class Holding {
  const Holding({required this.symbol, required this.qty, required this.investedPaise});

  final String symbol;
  final int qty;
  final int investedPaise;

  /// Average cost per share in paise (rounded half up for display only).
  int get avgCostPaise => qty == 0 ? 0 : Money.mulDivRound(investedPaise, 1, qty);

  int currentValue(int ltp) => ltp * qty;
  int pnl(int ltp) => currentValue(ltp) - investedPaise;

  Holding copyWith({int? qty, int? investedPaise}) =>
      Holding(symbol: symbol, qty: qty ?? this.qty, investedPaise: investedPaise ?? this.investedPaise);

  Map<String, dynamic> toJson() => {'symbol': symbol, 'qty': qty, 'invested': investedPaise};

  factory Holding.fromJson(Map<String, dynamic> j) => Holding(
        symbol: j['symbol'] as String,
        qty: j['qty'] as int,
        investedPaise: j['invested'] as int,
      );
}
