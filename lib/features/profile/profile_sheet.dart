import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../shared/widgets/info_row.dart';
import '../orders/orders_screen.dart';
import '../portfolio/portfolio_notifier.dart';

/// Profile bottom sheet: account snapshot plus order history and reset.
Future<void> showProfileSheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => Consumer(
      builder: (_, sheetRef, __) {
        final portfolio = sheetRef.watch(portfolioProvider);
        final text = Theme.of(sheetContext).textTheme;

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const CircleAvatar(radius: 26, child: Icon(Icons.person, size: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Demo account',
                              style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                          Text('Paper trading · simulated prices', style: text.bodySmall),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Column(
                      children: [
                        InfoRow(label: 'Wallet balance', value: formatInr(portfolio.balance)),
                        InfoRow(label: 'Holdings', value: '${portfolio.holdings.length}'),
                        InfoRow(label: 'Orders placed', value: '${portfolio.orders.length}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.receipt_long_outlined),
                  title: const Text('Order history'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    Navigator.of(context).push<void>(
                      MaterialPageRoute<void>(builder: (_) => const OrdersScreen()),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.restart_alt, color: kLoss),
                  title: const Text('Reset demo data'),
                  onTap: () {
                    Navigator.of(sheetContext).pop();
                    confirmResetDemoData(context, ref);
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Asks for confirmation, then restores the wallet and clears holdings/orders.
/// Watchlists are kept.
Future<void> confirmResetDemoData(BuildContext context, WidgetRef ref) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Reset demo data?'),
      content: const Text(
        'This clears your orders and holdings and restores the starting wallet '
        'balance. Watchlists are kept.',
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kLoss, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Reset'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;

  await ref.read(portfolioProvider.notifier).reset();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(const SnackBar(content: Text('Demo data reset')));
}