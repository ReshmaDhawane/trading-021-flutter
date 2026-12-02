/// The 10 NSE stocks used throughout the app, with starting prices in paise.
class StockInfo {
  const StockInfo(this.symbol, this.name, this.startPaise);
  final String symbol;
  final String name;
  final int startPaise;
}

const List<StockInfo> kStocks = [
  StockInfo('RELIANCE', 'Reliance Industries', 129850),
  StockInfo('TCS', 'Tata Consultancy Services', 412035),
  StockInfo('INFY', 'Infosys', 187560),
  StockInfo('HDFCBANK', 'HDFC Bank', 172840),
  StockInfo('ICICIBANK', 'ICICI Bank', 129415),
  StockInfo('SBIN', 'State Bank of India', 81270),
  StockInfo('ITC', 'ITC', 47655),
  StockInfo('LT', 'Larsen & Toubro', 361020),
  StockInfo('BHARTIARTL', 'Bharti Airtel', 162590),
  StockInfo('AXISBANK', 'Axis Bank', 115830),
];

final Map<String, StockInfo> kStockBySymbol = {for (final s in kStocks) s.symbol: s};

List<String> get kSymbols => kStocks.map((s) => s.symbol).toList(growable: false);
