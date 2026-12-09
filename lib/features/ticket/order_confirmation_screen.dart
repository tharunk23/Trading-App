import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../domain/models/order.dart';
import '../../../shared/widgets/info_row.dart';
import '../portfolio/portfolio_notifier.dart';

class OrderConfirmationScreen extends ConsumerWidget {
  const OrderConfirmationScreen({super.key, required this.order});

  final Order order;

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _time(DateTime t) =>
      '${t.year}-${_two(t.month)}-${_two(t.day)}  ${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final isBuy = order.side == OrderSide.buy;
    final balance = ref.watch(portfolioProvider).balance;

    return Scaffold(
      appBar: AppBar(title: const Text('Order confirmation')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const SizedBox(height: 16),
            const Icon(Icons.check_circle, size: 72, color: kGain),
            const SizedBox(height: 12),
            Text('Order executed',
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(
              '${isBuy ? 'Bought' : 'Sold'} ${order.quantity} × ${order.symbol}',
              textAlign: TextAlign.center,
              style: text.bodyLarge,
            ),
            const SizedBox(height: 24),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  children: [
                    InfoRow(label: 'Stock', value: order.symbol),
                    InfoRow(
                      label: 'Side',
                      value: isBuy ? 'BUY' : 'SELL',
                      valueColor: isBuy ? kGain : kLoss,
                    ),
                    InfoRow(label: 'Quantity', value: '${order.quantity}'),
                    InfoRow(label: 'Executed price', value: formatInr(order.price)),
                    InfoRow(label: 'Order value', value: formatInr(order.value)),
                    const Divider(height: 16),
                    InfoRow(label: 'Wallet balance', value: formatInr(balance)),
                    InfoRow(label: 'Time', value: _time(order.timestamp)),
                    InfoRow(label: 'Order ID', value: order.id),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: const Text('Done'),
            ),
          ],
        ),
      ),
    );
  }
}