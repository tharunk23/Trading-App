import 'package:decimal/decimal.dart';

import '../../core/money.dart';

class Stock {
  const Stock({required this.symbol, required this.name, required this.basePaise});

  final String symbol;
  final String name;

  /// Previous close / starting price in paise (integer, so it can be const).
  final int basePaise;

  Decimal get basePrice => paiseToDecimal(basePaise);
}
