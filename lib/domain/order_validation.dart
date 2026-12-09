import 'package:decimal/decimal.dart';

import '../core/money.dart';
import 'models/order.dart';

const int kMaxQuantityPerOrder = 100000;

class OrderCheck {
  const OrderCheck.valid(this.quantity) : error = null;
  const OrderCheck.invalid(this.error) : quantity = null;

  final int? quantity;
  final String? error;

  bool get isValid => error == null;
}

/// Validates the raw quantity text plus the balance / holdings rules.
/// Pure function: the ticket calls it live for inline errors, and the
/// portfolio notifier calls it again at submit time with the then-current LTP.
OrderCheck validateOrder({
  required OrderSide side,
  required String quantityText,
  required Decimal price,
  required Decimal balance,
  required int heldQuantity,
}) {
  final text = quantityText.trim();
  if (text.isEmpty) return const OrderCheck.invalid('Enter a quantity');

  if (RegExp(r'^-?\d+\.\d*$').hasMatch(text) || RegExp(r'^-?\d*\.\d+$').hasMatch(text)) {
    return const OrderCheck.invalid('Quantity must be a whole number');
  }

  final quantity = int.tryParse(text);
  if (quantity == null) return const OrderCheck.invalid('Enter a valid whole number');
  if (quantity < 1) return const OrderCheck.invalid('Quantity must be at least 1');
  if (quantity > kMaxQuantityPerOrder) {
    return const OrderCheck.invalid('Maximum quantity per order is $kMaxQuantityPerOrder');
  }

  if (side == OrderSide.buy) {
    final value = price * Decimal.fromInt(quantity);
    if (value > balance) {
      return OrderCheck.invalid(
        'Insufficient balance: order needs ${formatInr(value)} '
        'but only ${formatInr(balance)} is available',
      );
    }
  } else {
    if (heldQuantity == 0) return const OrderCheck.invalid("You don't hold any shares to sell");
    if (quantity > heldQuantity) {
      return OrderCheck.invalid('You can sell at most $heldQuantity shares');
    }
  }

  return OrderCheck.valid(quantity);
}
