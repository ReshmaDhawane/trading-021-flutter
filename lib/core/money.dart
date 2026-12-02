/// Money is stored as an integer number of paise (1 rupee = 100 paise).
///
/// Using integers end to end means there is no floating-point drift:
/// order value, wallet balance, average cost and P&L are all exact.
class Money {
  const Money._();

  /// Formats paise as an Indian-grouped rupee string, e.g. 123456789 -> "₹12,34,567.89".
  static String format(int paise, {bool withSymbol = true, bool signed = false}) {
    final negative = paise < 0;
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final fraction = (abs % 100).toString().padLeft(2, '0');
    final grouped = _indianGrouping(rupees.toString());
    final sign = negative ? '-' : (signed && paise > 0 ? '+' : '');
    return '$sign${withSymbol ? '₹' : ''}$grouped.$fraction';
  }

  /// Price without the currency symbol, e.g. 245035 -> "2,450.35".
  static String price(int paise) => format(paise, withSymbol: false);

  static String _indianGrouping(String digits) {
    if (digits.length <= 3) return digits;
    final last3 = digits.substring(digits.length - 3);
    var rest = digits.substring(0, digits.length - 3);
    final parts = <String>[];
    while (rest.length > 2) {
      parts.insert(0, rest.substring(rest.length - 2));
      rest = rest.substring(0, rest.length - 2);
    }
    if (rest.isNotEmpty) parts.insert(0, rest);
    return '${parts.join(',')},$last3';
  }

  /// Percentage with 2 decimals computed from integers: (part / whole) * 100.
  /// Returns "0.00%" when [whole] is zero.
  static String percent(int part, int whole, {bool signed = true}) {
    if (whole == 0) return '0.00%';
    // basis points (1/100 of a percent), rounded half away from zero
    final num = part * 10000;
    var bps = num ~/ whole;
    final rem = (num % whole).abs() * 2;
    if (rem >= whole.abs()) bps += (num < 0) != (whole < 0) ? -1 : 1;
    final negative = bps < 0;
    final abs = bps.abs();
    final sign = negative ? '-' : (signed && bps > 0 ? '+' : '');
    return '$sign${abs ~/ 100}.${(abs % 100).toString().padLeft(2, '0')}%';
  }

  /// Integer division of [a] * [b] / [c] rounded half up (all non-negative in our use).
  static int mulDivRound(int a, int b, int c) {
    if (c == 0) throw ArgumentError('Division by zero');
    final p = a * b;
    final q = p ~/ c;
    final r = p % c;
    return (r * 2 >= c) ? q + 1 : q;
  }
}
