/// One market snapshot for a symbol. All prices are in paise.
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.seq,
  });

  final String symbol;

  /// Last traded price (paise).
  final int ltp;

  /// Previous day's close (paise) - the base for change and change %.
  final int prevClose;

  /// Monotonic tick sequence number for this symbol.
  final int seq;

  int get change => ltp - prevClose;

  Quote next(int newLtp) => Quote(symbol: symbol, ltp: newLtp, prevClose: prevClose, seq: seq + 1);
}
