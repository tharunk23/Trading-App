import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/domain/models/order.dart';
import 'package:trading_app/domain/order_validation.dart';

OrderCheck _check(
  OrderSide side,
  String qty, {
  String price = '100',
  String balance = '1000',
  int held = 0,
}) =>
    validateOrder(
      side: side,
      quantityText: qty,
      price: Decimal.parse(price),
      balance: Decimal.parse(balance),
      heldQuantity: held,
    );

void main() {
  group('quantity input', () {
    const bad = ['', '  ', '0', '-3', '1.5', '2.0', '.5', 'abc', '1e3'];

    test('rejects empty, zero, negative, fractional and non-numeric (buy)', () {
      for (final q in bad) {
        final r = _check(OrderSide.buy, q);
        expect(r.isValid, isFalse, reason: 'buy "$q" should be invalid');
        expect(r.error, isNotNull);
      }
    });

    test('rejects the same inputs for sell', () {
      for (final q in bad) {
        expect(_check(OrderSide.sell, q, held: 100).isValid, isFalse, reason: 'sell "$q"');
      }
    });

    test('accepts a plain whole number', () {
      expect(_check(OrderSide.buy, ' 7 ').quantity, 7);
    });
  });

  group('buy', () {
    test('allows an order exactly equal to the balance', () {
      expect(_check(OrderSide.buy, '10').isValid, isTrue); // 10 x 100 = 1000
    });

    test('blocks an order above the balance', () {
      final r = _check(OrderSide.buy, '11');
      expect(r.isValid, isFalse);
      expect(r.error, contains('Insufficient balance'));
    });

    test('decimal math is exact: 3 x 0.1 fits a balance of 0.3', () {
      expect(_check(OrderSide.buy, '3', price: '0.1', balance: '0.3').isValid, isTrue);
    });
  });

  group('sell', () {
    test('blocks selling more than held', () {
      final r = _check(OrderSide.sell, '6', held: 5);
      expect(r.isValid, isFalse);
      expect(r.error, contains('at most 5'));
    });

    test('allows selling exactly what is held', () {
      expect(_check(OrderSide.sell, '5', held: 5).isValid, isTrue);
    });

    test('blocks selling when nothing is held', () {
      expect(_check(OrderSide.sell, '1', held: 0).isValid, isFalse);
    });
  });
}
