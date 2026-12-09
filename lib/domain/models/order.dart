import 'package:decimal/decimal.dart';

enum OrderSide { buy, sell }

/// A filled market order. `price` is the LTP captured at submission.
class Order {
  const Order({
    required this.id,
    required this.symbol,
    required this.side,
    required this.quantity,
    required this.price,
    required this.timestamp,
  });

  final String id;
  final String symbol;
  final OrderSide side;
  final int quantity;
  final Decimal price;
  final DateTime timestamp;

  /// quantity x price, exact.
  Decimal get value => price * Decimal.fromInt(quantity);

  Map<String, dynamic> toJson() => {
        'id': id,
        'symbol': symbol,
        'side': side.name,
        'quantity': quantity,
        'price': price.toString(),
        'timestamp': timestamp.toIso8601String(),
      };

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'] as String,
        symbol: json['symbol'] as String,
        side: OrderSide.values.byName(json['side'] as String),
        quantity: json['quantity'] as int,
        price: Decimal.parse(json['price'] as String),
        timestamp: DateTime.parse(json['timestamp'] as String),
      );
}
