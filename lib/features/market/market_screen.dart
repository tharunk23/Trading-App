
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/market/market_feed.dart';
import '../../data/stock_catalog.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/quote_tile.dart';
import '../ticket/ticket_screen.dart';

class MarketScreen extends ConsumerWidget {
  const MarketScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(marketFeedProvider);

    return Scaffold(
      body: Column(
        children: [
          const PageHeader(title: 'Market'),
          _TickRateBar(feed: feed),
          const Divider(height: 1),
          Expanded(
            child: ListView.separated(
              itemCount: kStocks.length,
              separatorBuilder: (_, __) => const Divider(height: 1),
              itemBuilder: (context, i) {
                final stock = kStocks[i];
                return QuoteTile(
                  key: ValueKey(stock.symbol),
                  stock: stock,
                  quote: feed.quoteOf(stock.symbol),
                  onTap: () => TicketScreen.open(context, stock.symbol),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Debug control for the feed's tick rate (per stock, per second).
class _TickRateBar extends StatelessWidget {
  const _TickRateBar({required this.feed});

  final MarketFeed feed;

  static const _options = [0.5, 1.0, 5.0, 20.0];

  static String _label(double r) => r == r.roundToDouble() ? '${r.toInt()}/s' : '$r/s';

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<double>(
      valueListenable: feed.tickRate,
      builder: (context, rate, _) {
        final total = (rate * feed.symbols.length).round();
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SegmentedButton<double>(
                showSelectedIcon: false,
                segments: [
                  for (final r in _options)
                    ButtonSegment(value: r, label: Text(_label(r))),
                ],
                selected: {rate},
                onSelectionChanged: (s) => feed.setTickRate(s.first),
              ),
              const SizedBox(height: 4),
              Text('Ticks per stock per second  ·  ≈ $total ticks/s total',
                  style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        );
      },
    );
  }
}