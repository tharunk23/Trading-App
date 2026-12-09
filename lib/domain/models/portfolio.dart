import 'package:decimal/decimal.dart';

import 'holding.dart';
import 'order.dart';

final Decimal kStartingBalance = Decimal.parse('1000000');

/// Immutable wallet + holdings + order history. Pure logic, no I/O.
class Portfolio {
  Portfolio({
    required this.balance,
    Map<String, Holding> holdings = const {},
    List<Order> orders = const [],
  })  : holdings = Map.unmodifiable(holdings),
        orders = List.unmodifiable(orders);

  factory Portfolio.initial() => Portfolio(balance: kStartingBalance);

  final Decimal balance;
  final Map<String, Holding> holdings;

  /// Newest first.
  final List<Order> orders;

  int heldQuantity(String symbol) => holdings[symbol]?.quantity ?? 0;

  Decimal get totalInvested =>
      holdings.values.fold(Decimal.zero, (sum, h) => sum + h.invested);

  /// Applies an already-validated order and returns the new portfolio.
  /// Throws [StateError] if the order would break an invariant.
  Portfolio apply(Order order) {
    final next = Map<String, Holding>.of(holdings);
    final existing = next[order.symbol];
    final Decimal newBalance;

    if (order.side == OrderSide.buy) {
      newBalance = balance - order.value;
      if (newBalance < Decimal.zero) throw StateError('Insufficient balance');
      next[order.symbol] = existing == null
          ? Holding(symbol: order.symbol, quantity: order.quantity, invested: order.value)
          : existing.copyWith(
              quantity: existing.quantity + order.quantity,
              invested: existing.invested + order.value,
            );
    } else {
      if (existing == null || existing.quantity < order.quantity) {
        throw StateError('Cannot sell more than held');
      }
      newBalance = balance + order.value;
      final remaining = existing.quantity - order.quantity;
      if (remaining == 0) {
        next.remove(order.symbol);
      } else {
        // Remove the sold shares' proportional share of cost, rounded to paise.
        final costRemoved = (existing.invested *
                Decimal.fromInt(order.quantity) /
                Decimal.fromInt(existing.quantity))
            .toDecimal(scaleOnInfinitePrecision: 8)
            .round(scale: 2);
        next[order.symbol] = existing.copyWith(
          quantity: remaining,
          invested: existing.invested - costRemoved,
        );
      }
    }

    return Portfolio(balance: newBalance, holdings: next, orders: [order, ...orders]);
  }

  Map<String, dynamic> toJson() => {
        'balance': balance.toString(),
        'holdings': holdings.values.map((h) => h.toJson()).toList(),
        'orders': orders.map((o) => o.toJson()).toList(),
      };

  factory Portfolio.fromJson(Map<String, dynamic> json) {
    final balance = Decimal.parse(json['balance'] as String);
    if (balance < Decimal.zero) throw const FormatException('Negative balance');

    final holdings = <String, Holding>{};
    for (final item in (json['holdings'] as List).cast<Map<String, dynamic>>()) {
      final h = Holding.fromJson(item);
      holdings[h.symbol] = h;
    }
    final orders = (json['orders'] as List)
        .cast<Map<String, dynamic>>()
        .map(Order.fromJson)
        .toList();

    return Portfolio(balance: balance, holdings: holdings, orders: orders);
  }
}
