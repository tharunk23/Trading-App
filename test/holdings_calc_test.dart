import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/domain/models/holding.dart';
import 'package:trading_app/features/holdings/holdings_calc.dart';

Holding _h(String symbol, int qty, String invested) =>
    Holding(symbol: symbol, quantity: qty, invested: Decimal.parse(invested));

Decimal _d(String s) => Decimal.parse(s);

void main() {
  // A: value 1100, pnl +100 | B: value 900, pnl -100 | C: value 1000, pnl +200
  final holdings = [_h('A', 10, '1000'), _h('B', 10, '1000'), _h('C', 20, '800')];
  final ltps = {'A': _d('110'), 'B': _d('90'), 'C': _d('50')};

  List<String> order(HoldingSortKey key, {required bool asc}) => sortHoldings(
        holdings,
        key: key,
        ascending: asc,
        ltpOf: (s) => ltps[s]!,
      ).map((h) => h.symbol).toList();

  test('sorts by P&L descending (the default) and ascending', () {
    expect(order(HoldingSortKey.pnl, asc: false), ['C', 'A', 'B']);
    expect(order(HoldingSortKey.pnl, asc: true), ['B', 'A', 'C']);
  });

  test('sorts by current value and by symbol', () {
    expect(order(HoldingSortKey.value, asc: false), ['A', 'C', 'B']);
    expect(order(HoldingSortKey.symbol, asc: true), ['A', 'B', 'C']);
  });

  test('a row crossing from loss to gain reorders when prices move', () {
    ltps['B'] = _d('130'); // B: pnl -100 -> +300
    expect(order(HoldingSortKey.pnl, asc: false), ['B', 'C', 'A']);
    ltps['B'] = _d('90');
  });

  test('summary equals the sum of the individual rows', () {
    final s = summarizeHoldings(holdings, (sym) => ltps[sym]!);

    expect(s.invested, _d('2800'));
    expect(s.currentValue, _d('3000'));
    expect(s.pnl, _d('200'));
    expect(s.pnlPercent, _d('7.14'));

    final rowPnlSum =
        holdings.fold(Decimal.zero, (sum, h) => sum + h.pnl(ltps[h.symbol]!));
    expect(s.pnl, rowPnlSum);
  });

  test('empty portfolio summarises to zero without dividing by zero', () {
    final s = summarizeHoldings(const [], (_) => Decimal.zero);
    expect(s.pnl, Decimal.zero);
    expect(s.pnlPercent, Decimal.zero);
  });
}