import 'dart:convert';

import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:trading_app/domain/models/order.dart';
import 'package:trading_app/domain/models/portfolio.dart';

Order _order(OrderSide side, int qty, String price, {String symbol = 'TCS'}) => Order(
      id: '${side.name}-$symbol-$qty-$price',
      symbol: symbol,
      side: side,
      quantity: qty,
      price: Decimal.parse(price),
      timestamp: DateTime(2026, 12, 9),
    );

Decimal _d(String s) => Decimal.parse(s);

void main() {
  test('buy creates a holding and deducts the wallet', () {
    final p = Portfolio.initial().apply(_order(OrderSide.buy, 10, '100.05'));
    expect(p.balance, _d('998999.5'));
    expect(p.holdings['TCS']!.quantity, 10);
    expect(p.holdings['TCS']!.invested, _d('1000.5'));
    expect(p.holdings['TCS']!.avgCost, _d('100.05'));
    expect(p.orders.length, 1);
  });

  test('a second buy updates quantity and weighted average cost', () {
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 10, '100'))
        .apply(_order(OrderSide.buy, 10, '110'));
    final h = p.holdings['TCS']!;
    expect(h.quantity, 20);
    expect(h.invested, _d('2100'));
    expect(h.avgCost, _d('105'));
    expect(p.holdings.length, 1);
  });

  test('partial sell reduces quantity, keeps avg cost, credits the wallet', () {
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 10, '100'))
        .apply(_order(OrderSide.buy, 10, '110'))
        .apply(_order(OrderSide.sell, 5, '120'));
    final h = p.holdings['TCS']!;
    expect(h.quantity, 15);
    expect(h.invested, _d('1575'));
    expect(h.avgCost, _d('105'));
    expect(p.balance, _d('998500')); // 1,000,000 - 1,000 - 1,100 + 600
  });

  test('selling the full quantity removes the holding', () {
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 10, '100'))
        .apply(_order(OrderSide.sell, 10, '90'));
    expect(p.holdings, isEmpty);
    expect(p.balance, _d('999900'));
    expect(p.orders.length, 2);
    expect(p.orders.first.side, OrderSide.sell); // newest first
  });

  test('cost basis stays exact to the paisa after a rounding sell', () {
    // invested = 10.00 + 2 x 10.01 = 30.02 over 3 shares; selling 1 removes 10.0066... -> 10.01
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 1, '10.00'))
        .apply(_order(OrderSide.buy, 2, '10.01'))
        .apply(_order(OrderSide.sell, 1, '12'));
    final h = p.holdings['TCS']!;
    expect(h.quantity, 2);
    expect(h.invested, _d('20.01'));
    expect(h.invested, h.invested.round(scale: 2));
  });

  test('total invested equals the sum of rows', () {
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 3, '33.34', symbol: 'ITC'))
        .apply(_order(OrderSide.buy, 7, '10.01', symbol: 'SBIN'));
    final sum = p.holdings.values.fold(Decimal.zero, (s, h) => s + h.invested);
    expect(p.totalInvested, sum);
  });

  test('invariants: cannot oversell or overspend', () {
    expect(() => Portfolio.initial().apply(_order(OrderSide.sell, 1, '100')), throwsStateError);
    expect(() => Portfolio.initial().apply(_order(OrderSide.buy, 100000, '100')), throwsStateError);
  });

  test('JSON round trip preserves everything', () {
    final p = Portfolio.initial()
        .apply(_order(OrderSide.buy, 10, '100.05'))
        .apply(_order(OrderSide.buy, 4, '55.55', symbol: 'ITC'))
        .apply(_order(OrderSide.sell, 3, '101', symbol: 'TCS'));

    final back = Portfolio.fromJson(jsonDecode(jsonEncode(p.toJson())) as Map<String, dynamic>);

    expect(back.balance, p.balance);
    expect(back.holdings.keys.toSet(), p.holdings.keys.toSet());
    for (final s in p.holdings.keys) {
      expect(back.holdings[s]!.quantity, p.holdings[s]!.quantity);
      expect(back.holdings[s]!.invested, p.holdings[s]!.invested);
    }
    expect(back.orders.map((o) => o.id).toList(), p.orders.map((o) => o.id).toList());
  });
}
