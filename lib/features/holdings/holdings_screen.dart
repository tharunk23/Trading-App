


import 'dart:ui' show FontFeature;

import 'package:decimal/decimal.dart';
import 'package:flutter/foundation.dart' show ValueListenable, listEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/market/market_feed.dart';
import '../../domain/models/holding.dart';
import '../../domain/models/quote.dart';
import '../../shared/widgets/page_header.dart';
import '../orders/orders_screen.dart';
import '../portfolio/portfolio_notifier.dart';
import '../profile/profile_sheet.dart';
import '../ticket/ticket_screen.dart';
import 'holdings_calc.dart';

const _tabular = [FontFeature.tabularFigures()];

String _signedInr(Decimal v) {
  final rounded = v.round(scale: 2);
  return rounded > Decimal.zero ? '+${formatInr(rounded)}' : formatInr(rounded);
}

Color _pnlColor(Decimal v) => v >= Decimal.zero ? kGain : kLoss;

class HoldingsScreen extends ConsumerStatefulWidget {
  const HoldingsScreen({super.key});

  @override
  ConsumerState<HoldingsScreen> createState() => _HoldingsScreenState();
}

class _HoldingsScreenState extends ConsumerState<HoldingsScreen> {
  HoldingSortKey _key = HoldingSortKey.pnl; // default: P&L, descending
  bool _ascending = false;

  void _selectKey(HoldingSortKey key) {
    setState(() {
      _key = key;
      _ascending = key == HoldingSortKey.symbol; // A-Z, but biggest-first for money
    });
  }

  @override
  Widget build(BuildContext context) {
    final feed = ref.watch(marketFeedProvider);
    final portfolio = ref.watch(portfolioProvider);
    final holdings = portfolio.holdings.values.toList();

    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: 'Holdings',
            actions: [
              IconButton(
                tooltip: 'Order history',
                icon: const Icon(Icons.receipt_long_outlined),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => const OrdersScreen()),
                ),
              ),
              IconButton(
                tooltip: 'Reset demo data',
                icon: const Icon(Icons.restart_alt),
                onPressed: () => confirmResetDemoData(context, ref),
              ),
            ],
          ),
          _WalletBar(balance: portfolio.balance),
          if (holdings.isEmpty)
            const Expanded(child: _EmptyState())
          else ...[
            _SummaryCard(feed: feed, holdings: holdings),
            _SortBar(
              selected: _key,
              ascending: _ascending,
              onSelect: _selectKey,
              onToggleDirection: () => setState(() => _ascending = !_ascending),
            ),
            const Divider(height: 1),
            Expanded(
              child: _HoldingsList(
                feed: feed,
                holdings: holdings,
                sortKey: _key,
                ascending: _ascending,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _WalletBar extends StatelessWidget {
  const _WalletBar({required this.balance});

  final Decimal balance;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Wallet balance', style: text.bodyMedium),
          Text(formatInr(balance),
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700, fontFeatures: _tabular)),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.work_outline, size: 64, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text('No holdings yet', style: text.titleMedium),
            const SizedBox(height: 4),
            Text('Buy a stock from the Market tab and it will show up here.',
                textAlign: TextAlign.center, style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Totals. Listens to every held symbol, so it recomputes on any tick, but it
/// is one small card: the cost is a handful of Decimal additions.
class _SummaryCard extends StatelessWidget {
  const _SummaryCard({required this.feed, required this.holdings});

  final MarketFeed feed;
  final List<Holding> holdings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: AnimatedBuilder(
          animation: feed.quotesOf(holdings.map((h) => h.symbol)),
          builder: (context, _) {
            final s = summarizeHoldings(holdings, (sym) => feed.latest(sym).ltp);
            final color = _pnlColor(s.pnl);
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current value', style: text.bodySmall),
                Text(formatInr(s.currentValue),
                    style: text.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w700, fontFeatures: _tabular)),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _Stat(label: 'Invested', value: formatInr(s.invested))),
                    Expanded(
                      child: _Stat(
                        label: 'Total P&L',
                        value: '${_signedInr(s.pnl)} (${formatPercent(s.pnlPercent)})',
                        color: color,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.bodySmall),
        Text(value,
            style: text.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700, color: color, fontFeatures: _tabular)),
      ],
    );
  }
}

class _SortBar extends StatelessWidget {
  const _SortBar({
    required this.selected,
    required this.ascending,
    required this.onSelect,
    required this.onToggleDirection,
  });

  final HoldingSortKey selected;
  final bool ascending;
  final ValueChanged<HoldingSortKey> onSelect;
  final VoidCallback onToggleDirection;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: SegmentedButton<HoldingSortKey>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: HoldingSortKey.pnl, label: Text('P&L')),
                ButtonSegment(value: HoldingSortKey.value, label: Text('Value')),
                ButtonSegment(value: HoldingSortKey.symbol, label: Text('Symbol')),
              ],
              selected: {selected},
              onSelectionChanged: (s) => onSelect(s.first),
            ),
          ),
          IconButton(
            tooltip: ascending ? 'Ascending' : 'Descending',
            icon: Icon(ascending ? Icons.arrow_upward : Icons.arrow_downward),
            onPressed: onToggleDirection,
          ),
        ],
      ),
    );
  }
}

/// The sorted list.
///
/// Ticks only re-sort an internal list; `setState` is called ONLY when the
/// resulting order actually changes (e.g. a row crosses from loss to gain and
/// moves up). On an ordinary tick the list is not rebuilt at all: each row
/// updates itself through its own ValueListenableBuilder.
class _HoldingsList extends StatefulWidget {
  const _HoldingsList({
    required this.feed,
    required this.holdings,
    required this.sortKey,
    required this.ascending,
  });

  final MarketFeed feed;
  final List<Holding> holdings;
  final HoldingSortKey sortKey;
  final bool ascending;

  @override
  State<_HoldingsList> createState() => _HoldingsListState();
}

class _HoldingsListState extends State<_HoldingsList> {
  late Listenable _ticks;
  late List<Holding> _sorted;

  @override
  void initState() {
    super.initState();
    _sorted = _computeSorted();
    _bind();
  }

  @override
  void didUpdateWidget(_HoldingsList old) {
    super.didUpdateWidget(old);
    _unbind();
    _bind();
    _sorted = _computeSorted(); // holdings or sort option changed
  }

  @override
  void dispose() {
    _unbind();
    super.dispose();
  }

  void _bind() {
    _ticks = widget.feed.quotesOf(widget.holdings.map((h) => h.symbol));
    _ticks.addListener(_onTick);
  }

  void _unbind() => _ticks.removeListener(_onTick);

  List<Holding> _computeSorted() => sortHoldings(
        widget.holdings,
        key: widget.sortKey,
        ascending: widget.ascending,
        ltpOf: (sym) => widget.feed.latest(sym).ltp,
      );

  void _onTick() {
    final next = _computeSorted();
    final changed = !listEquals(
      next.map((h) => h.symbol).toList(),
      _sorted.map((h) => h.symbol).toList(),
    );
    if (changed) setState(() => _sorted = next);
  }

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      itemCount: _sorted.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final h = _sorted[i];
        return _HoldingRow(
          key: ValueKey(h.symbol),
          holding: h,
          quote: widget.feed.quoteOf(h.symbol),
          onTap: () => TicketScreen.open(context, h.symbol),
        );
      },
    );
  }
}

class _HoldingRow extends StatelessWidget {
  const _HoldingRow({super.key, required this.holding, required this.quote, required this.onTap});

  final Holding holding;
  final ValueListenable<Quote> quote;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return RepaintBoundary(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: ValueListenableBuilder<Quote>(
            valueListenable: quote,
            builder: (context, q, _) {
              final pnl = holding.pnl(q.ltp);
              final color = _pnlColor(pnl);
              return Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(holding.symbol,
                            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text('Qty ${holding.quantity} · Avg ${formatInr(holding.avgCost)}',
                            style: text.bodySmall?.copyWith(fontFeatures: _tabular)),
                        Text('Invested ${formatInr(holding.invested)}',
                            style: text.bodySmall?.copyWith(fontFeatures: _tabular)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${_signedInr(pnl)} (${formatPercent(holding.pnlPercent(q.ltp))})',
                        style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700, color: color, fontFeatures: _tabular),
                      ),
                      const SizedBox(height: 2),
                      Text('LTP ${formatInr(q.ltp)}',
                          style: text.bodySmall?.copyWith(fontFeatures: _tabular)),
                      Text('Value ${formatInr(holding.currentValue(q.ltp))}',
                          style: text.bodySmall?.copyWith(fontFeatures: _tabular)),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}