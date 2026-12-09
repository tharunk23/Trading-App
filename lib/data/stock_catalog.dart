import '../domain/models/stock.dart';

/// The 10 tradable stocks. Prices are in paise and multiples of the 5-paise tick.
const List<Stock> kStocks = [
  Stock(symbol: 'RELIANCE', name: 'Reliance Industries', basePaise: 294560),
  Stock(symbol: 'TCS', name: 'Tata Consultancy Services', basePaise: 412030),
  Stock(symbol: 'INFY', name: 'Infosys', basePaise: 186045),
  Stock(symbol: 'HDFCBANK', name: 'HDFC Bank', basePaise: 172510),
  Stock(symbol: 'ICICIBANK', name: 'ICICI Bank', basePaise: 128575),
  Stock(symbol: 'SBIN', name: 'State Bank of India', basePaise: 83540),
  Stock(symbol: 'ITC', name: 'ITC Ltd', basePaise: 46525),
  Stock(symbol: 'LT', name: 'Larsen & Toubro', basePaise: 365080),
  Stock(symbol: 'BHARTIARTL', name: 'Bharti Airtel', basePaise: 161090),
  Stock(symbol: 'AXISBANK', name: 'Axis Bank', basePaise: 118555),
];

Stock? stockBySymbol(String symbol) {
  for (final s in kStocks) {
    if (s.symbol == symbol) return s;
  }
  return null;
}
