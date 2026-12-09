import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/market/market_feed.dart';
import '../../data/stock_catalog.dart';
import '../../domain/models/order.dart';
import '../../domain/models/portfolio.dart';
import '../../domain/order_validation.dart';

final portfolioProvider =
    NotifierProvider<PortfolioNotifier, Portfolio>(PortfolioNotifier.new);

class OrderResult {
  const OrderResult.success(this.order) : error = null;
  const OrderResult.failure(this.error) : order = null;

  final Order? order;
  final String? error;

  bool get isSuccess => order != null;
}

class PortfolioNotifier extends Notifier<Portfolio> {
  @override
  Portfolio build() => ref.read(portfolioRepositoryProvider).load();

  /// Places a market order at the LTP *at this instant*.
  ///
  /// Validate -> price -> apply -> publish happen synchronously (no `await`
  /// between them), so a double-tap can never validate against stale state.
  Future<OrderResult> placeOrder({
    required String symbol,
    required OrderSide side,
    required String quantityText,
  }) async {
    if (stockBySymbol(symbol) == null) {
      return OrderResult.failure('Unknown stock: $symbol');
    }

    final price = ref.read(marketFeedProvider).latest(symbol).ltp;
    final before = state;

    final check = validateOrder(
      side: side,
      quantityText: quantityText,
      price: price,
      balance: before.balance,
      heldQuantity: before.heldQuantity(symbol),
    );
    if (!check.isValid) return OrderResult.failure(check.error!);

    final order = Order(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      symbol: symbol,
      side: side,
      quantity: check.quantity!,
      price: price,
      timestamp: DateTime.now(),
    );

    final after = before.apply(order);
    state = after;

    try {
      await ref.read(portfolioRepositoryProvider).save(after);
    } catch (e) {
      debugPrint('PortfolioNotifier: save failed ($e)');
      if (identical(state, after)) state = before; // roll back
      return const OrderResult.failure('Could not save the order. Please try again.');
    }
    return OrderResult.success(order);
  }

  /// Demo helper: wipe wallet, holdings and history back to the starting state.
  Future<void> reset() async {
    final fresh = Portfolio.initial();
    state = fresh;
    await ref.read(portfolioRepositoryProvider).save(fresh);
  }
}
