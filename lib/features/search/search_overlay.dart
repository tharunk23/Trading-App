import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/stock_catalog.dart';
import '../../domain/models/quote.dart';
import '../../domain/models/stock.dart';
import '../../shared/widgets/quote_tile.dart';
import '../ticket/ticket_screen.dart';

/// Search overlay that drops down over the current page.
/// Empty query: a few "trending" stocks. Typing: live-priced matches.
/// Tapping a stock closes the overlay and opens its Buy/Sell ticket.
Future<void> showSearchOverlay(BuildContext context) {
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Close search',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 200),
    pageBuilder: (dialogContext, _, __) => _SearchOverlay(
      onSelect: (symbol) {
        Navigator.of(dialogContext).pop();
        TicketScreen.open(context, symbol);
      },
    ),
    transitionBuilder: (context, animation, _, child) {
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, -0.04), end: Offset.zero)
              .animate(curved),
          child: child,
        ),
      );
    },
  );
}

class _SearchOverlay extends ConsumerStatefulWidget {
  const _SearchOverlay({required this.onSelect});

  final ValueChanged<String> onSelect;

  @override
  ConsumerState<_SearchOverlay> createState() => _SearchOverlayState();
}

class _SearchOverlayState extends ConsumerState<_SearchOverlay> {
  final _controller = TextEditingController();

  /// A fresh random pick every time the overlay opens.
  late final List<Stock> _trending = ([...kStocks]..shuffle(math.Random())).take(5).toList();

  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Stock> get _results {
    final q = _query.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return kStocks
        .where((s) => s.symbol.toLowerCase().contains(q) || s.name.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final media = MediaQuery.of(context);
    // Leave room for the status bar and the keyboard.
    final maxHeight = math.max(220.0, media.size.height - media.viewInsets.bottom - 24);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Material(
          color: theme.colorScheme.surface,
          elevation: 8,
          clipBehavior: Clip.antiAlias,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
          child: SafeArea(
            bottom: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          autofocus: true,
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: 'Search stocks, e.g. TCS or Infosys',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _query.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: 'Clear',
                                    icon: const Icon(Icons.close),
                                    onPressed: () {
                                      _controller.clear();
                                      setState(() => _query = '');
                                    },
                                  ),
                            filled: true,
                            isDense: true,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          onChanged: (v) => setState(() => _query = v),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(child: _buildBody(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final feed = ref.watch(marketFeedProvider);
    final text = Theme.of(context).textTheme;

    if (_query.trim().isEmpty) {
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.only(bottom: 8),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department_outlined, size: 20, color: kLoss),
                const SizedBox(width: 8),
                Text('Trending searches',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          for (final stock in _trending)
            ListTile(
              leading: const Icon(Icons.trending_up, color: kGain),
              title: Text(stock.symbol, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(stock.name, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: ValueListenableBuilder<Quote>(
                valueListenable: feed.quoteOf(stock.symbol),
                builder: (context, q, _) => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(formatInr(q.ltp), style: text.bodyMedium),
                    Text(
                      formatPercent(q.changePercent),
                      style: text.bodySmall?.copyWith(color: q.isGain ? kGain : kLoss),
                    ),
                  ],
                ),
              ),
              onTap: () => widget.onSelect(stock.symbol),
            ),
        ],
      );
    }

    final results = _results;
    if (results.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Text('No stocks match "${_query.trim()}"', style: text.bodyMedium),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      itemCount: results.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final stock = results[i];
        return QuoteTile(
          key: ValueKey(stock.symbol),
          stock: stock,
          quote: feed.quoteOf(stock.symbol),
          onTap: () => widget.onSelect(stock.symbol),
        );
      },
    );
  }
}