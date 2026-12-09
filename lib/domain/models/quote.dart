import 'package:decimal/decimal.dart';

import '../../core/money.dart';

enum PriceDirection { up, down, flat }

/// Immutable snapshot of one stock's market data.
class Quote {
  const Quote({
    required this.symbol,
    required this.ltp,
    required this.prevClose,
    required this.direction,
    required this.timestamp,
  });

  final String symbol;
  final Decimal ltp;
  final Decimal prevClose;

  /// Direction of the most recent tick (drives the flash colour).
  final PriceDirection direction;
  final DateTime timestamp;

  Decimal get change => ltp - prevClose;
  Decimal get changePercent => percentOf(change, prevClose);
  bool get isGain => change >= Decimal.zero;
}
