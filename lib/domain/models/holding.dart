import 'package:decimal/decimal.dart';

import '../../core/money.dart';

/// A position in one stock.
///
/// We store the exact amount invested (a Decimal in paise precision) instead of
/// a rounded average price. Average cost is derived for display, so
/// `sum(row.invested)` is always exactly the portfolio's total invested and
/// money never drifts through repeated rounding.
class Holding {
  const Holding({required this.symbol, required this.quantity, required this.invested});

  final String symbol;
  final int quantity;
  final Decimal invested;

  Decimal get avgCost => (invested / Decimal.fromInt(quantity))
      .toDecimal(scaleOnInfinitePrecision: 8)
      .round(scale: 2);

  Decimal currentValue(Decimal ltp) => ltp * Decimal.fromInt(quantity);
  Decimal pnl(Decimal ltp) => currentValue(ltp) - invested;
  Decimal pnlPercent(Decimal ltp) => percentOf(pnl(ltp), invested);

  Holding copyWith({int? quantity, Decimal? invested}) => Holding(
        symbol: symbol,
        quantity: quantity ?? this.quantity,
        invested: invested ?? this.invested,
      );

  Map<String, dynamic> toJson() => {
        'symbol': symbol,
        'quantity': quantity,
        'invested': invested.toString(),
      };

  factory Holding.fromJson(Map<String, dynamic> json) {
    final quantity = json['quantity'] as int;
    if (quantity < 1) throw const FormatException('Invalid holding quantity');
    return Holding(
      symbol: json['symbol'] as String,
      quantity: quantity,
      invested: Decimal.parse(json['invested'] as String),
    );
  }
}
