import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/core/money.dart';

void main() {
  test('0.1 + 0.2 is exactly 0.3 (no floating-point drift)', () {
    expect(Decimal.parse('0.1') + Decimal.parse('0.2'), Decimal.parse('0.3'));
  });

  test('paiseToDecimal', () {
    expect(paiseToDecimal(294560), Decimal.parse('2945.6'));
    expect(paiseToDecimal(5), Decimal.parse('0.05'));
  });

  test('formatInr uses Indian digit grouping', () {
    expect(formatInr(Decimal.parse('1234567.5')), '₹12,34,567.50');
    expect(formatInr(Decimal.parse('999')), '₹999.00');
    expect(formatInr(Decimal.parse('-999.999')), '-₹1,000.00');
  });

  test('formatSigned / formatPercent', () {
    expect(formatSigned(Decimal.parse('1.5')), '+1.50');
    expect(formatSigned(Decimal.parse('-1.5')), '-1.50');
    expect(formatSigned(Decimal.zero), '0.00');
    expect(formatPercent(Decimal.parse('0.125')), '+0.13%');
  });

  test('percentOf is zero-safe', () {
    expect(percentOf(Decimal.parse('5'), Decimal.zero), Decimal.zero);
    expect(percentOf(Decimal.parse('1.5'), Decimal.parse('100')), Decimal.parse('1.5'));
  });
}
