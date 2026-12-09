import 'package:decimal/decimal.dart';

import '../../core/money.dart';
import '../../domain/models/holding.dart';

enum HoldingSortKey { pnl, value, symbol }

typedef LtpLookup = Decimal Function(String symbol);

/// Portfolio totals, computed from the same Decimal rows the list shows,
/// so the summary always equals the sum of the individual rows.
class PortfolioSummary {
  const PortfolioSummary({required this.invested, required this.currentValue});

  final Decimal invested;
  final Decimal currentValue;

  Decimal get pnl => currentValue - invested;
  Decimal get pnlPercent => percentOf(pnl, invested);
}

PortfolioSummary summarizeHoldings(Iterable<Holding> holdings, LtpLookup ltpOf) {
  var invested = Decimal.zero;
  var value = Decimal.zero;
  for (final h in holdings) {
    invested += h.invested;
    value += h.currentValue(ltpOf(h.symbol));
  }
  return PortfolioSummary(invested: invested, currentValue: value);
}

/// Returns a new sorted list. Ties fall back to symbol so the order is stable
/// (rows do not jitter when two values are equal).
List<Holding> sortHoldings(
  Iterable<Holding> holdings, {
  required HoldingSortKey key,
  required bool ascending,
  required LtpLookup ltpOf,
}) {
  int compare(Holding a, Holding b) {
    final c = switch (key) {
      HoldingSortKey.pnl => a.pnl(ltpOf(a.symbol)).compareTo(b.pnl(ltpOf(b.symbol))),
      HoldingSortKey.value =>
        a.currentValue(ltpOf(a.symbol)).compareTo(b.currentValue(ltpOf(b.symbol))),
      HoldingSortKey.symbol => a.symbol.compareTo(b.symbol),
    };
    return c != 0 ? c : a.symbol.compareTo(b.symbol);
  }

  final list = holdings.toList();
  list.sort((a, b) => ascending ? compare(a, b) : compare(b, a));
  return list;
}