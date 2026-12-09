import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/models/order.dart';
import '../portfolio/portfolio_notifier.dart';

/// Every order ever placed, newest first. Persisted with the portfolio.
class OrdersScreen extends ConsumerWidget {
  const OrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orders = ref.watch(portfolioProvider).orders;

    return Scaffold(
      appBar: AppBar(title: const Text('Order history')),
      body: orders.isEmpty
          ? const _EmptyOrders()
          : ListView.separated(
              itemCount: orders.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) => _OrderTile(order: orders[i]),
            ),
    );
  }
}

class _EmptyOrders extends StatelessWidget {
  const _EmptyOrders();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 64, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text('No orders yet', style: text.titleMedium),
            const SizedBox(height: 4),
            Text('Orders you place will be listed here.',
                textAlign: TextAlign.center, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

class _OrderTile extends StatelessWidget {
  const _OrderTile({required this.order});

  final Order order;

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _time(DateTime t) =>
      '${_two(t.day)} ${_months[t.month - 1]} ${t.year}, '
      '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final isBuy = order.side == OrderSide.buy;
    final color = isBuy ? kGain : kLoss;

    return ListTile(
      isThreeLine: true,
      leading: CircleAvatar(
        backgroundColor: color.withValues(alpha: 0.18),
        child: Text(
          isBuy ? 'B' : 'S',
          style: TextStyle(color: color, fontWeight: FontWeight.w700),
        ),
      ),
      title: Text(order.symbol, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${order.quantity} × ${formatInr(order.price)}\n${_time(order.timestamp)}'),
      // Shows the effect on the wallet: a buy spends cash, a sell returns it.
      trailing: Text(
        '${isBuy ? '-' : '+'}${formatInr(order.value)}',
        style: text.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}