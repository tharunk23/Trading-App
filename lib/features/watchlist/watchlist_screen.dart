
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme.dart';
import '../../data/stock_catalog.dart';
import '../../domain/models/watchlist.dart';
import '../../shared/widgets/page_header.dart';
import '../../shared/widgets/quote_tile.dart';
import '../ticket/ticket_screen.dart';
import 'name_dialog.dart';
import 'stock_picker_sheet.dart';
import 'watchlist_notifier.dart';

class WatchlistScreen extends ConsumerWidget {
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistProvider);
    final selected = state.selected;

    return Scaffold(
      body: Column(
        children: [
          PageHeader(
            title: 'Watchlist',
            actions: [
              if (selected != null) ...[
                IconButton(
                  tooltip: 'Add stocks',
                  icon: const Icon(Icons.add),
                  onPressed: () => _addStocks(context, ref, selected),
                ),
                IconButton(
                  tooltip: 'Rename watchlist',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => _rename(context, ref, selected),
                ),
                IconButton(
                  tooltip: 'Delete watchlist',
                  icon: const Icon(Icons.delete_forever_outlined, color: kLoss),
                  onPressed: () => _delete(context, ref, selected),
                ),
              ],
            ],
          ),
          if (state.lists.isNotEmpty)
            _ListChips(
              lists: state.lists,
              selectedId: selected?.id,
              onSelect: (id) => ref.read(watchlistProvider.notifier).select(id),
              onNew: () => _create(context, ref),
            ),
          // Only shown when the selected watchlist actually has stocks.
          if (selected != null && selected.symbols.isNotEmpty)
            _CountCard(count: selected.symbols.length),
          Expanded(
            child: selected == null
                ? _CenteredMessage(
                    icon: Icons.star_border,
                    title: 'No watchlists',
                    subtitle: 'Create a watchlist to start tracking stocks.',
                    buttonLabel: 'Create watchlist',
                    onPressed: () => _create(context, ref),
                  )
                : selected.symbols.isEmpty
                    ? _CenteredMessage(
                        icon: Icons.playlist_add,
                        title: 'This watchlist is empty',
                        subtitle: 'Add stocks to see their live prices here.',
                        buttonLabel: 'Add stocks',
                        onPressed: () => _addStocks(context, ref, selected),
                      )
                    : _StockList(watchlist: selected),
          ),
        ],
      ),
    );
  }
}

// ---- actions ---------------------------------------------------------------

Future<void> _create(BuildContext context, WidgetRef ref) async {
  final name = await showNameDialog(
    context,
    title: 'New watchlist',
    initial: nextDefaultWatchlistName(ref.read(watchlistProvider).lists),
    confirmLabel: 'Create',
    validate: (n) => validateWatchlistName(n, ref.read(watchlistProvider).lists),
  );
  if (name == null || !context.mounted) return;
  ref.read(watchlistProvider.notifier).create(name);
}

Future<void> _rename(BuildContext context, WidgetRef ref, Watchlist list) async {
  final name = await showNameDialog(
    context,
    title: 'Rename watchlist',
    initial: list.name,
    validate: (n) =>
        validateWatchlistName(n, ref.read(watchlistProvider).lists, excludeId: list.id),
  );
  if (name == null || !context.mounted) return;
  ref.read(watchlistProvider.notifier).rename(list.id, name);
}

Future<void> _delete(BuildContext context, WidgetRef ref, Watchlist list) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete "${list.name}"?'),
      content: const Text('This watchlist and its stocks will be removed.'),
      actions: [
        TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Cancel')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: kLoss, foregroundColor: Colors.white),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: const Text('Delete'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  ref.read(watchlistProvider.notifier).delete(list.id);
}

Future<void> _addStocks(BuildContext context, WidgetRef ref, Watchlist list) async {
  final picked = await showStockPicker(context, existing: list.symbols.toSet());
  if (picked == null || picked.isEmpty || !context.mounted) return;
  ref.read(watchlistProvider.notifier).addSymbols(list.id, picked);
}

// ---- widgets ---------------------------------------------------------------

class _ListChips extends StatelessWidget {
  const _ListChips({
    required this.lists,
    required this.selectedId,
    required this.onSelect,
    required this.onNew,
  });

  final List<Watchlist> lists;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          for (final l in lists)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(l.name),
                selected: l.id == selectedId,
                onSelected: (_) => onSelect(l.id),
              ),
            ),
          ActionChip(
            avatar: const Icon(Icons.add, size: 18),
            label: const Text('New'),
            onPressed: onNew,
          ),
        ],
      ),
    );
  }
}

/// "Total stocks: N" for the selected watchlist. Not built for empty lists.
class _CountCard extends StatelessWidget {
  const _CountCard({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(Icons.format_list_numbered,
                size: 20, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 10),
            Expanded(child: Text('Total stocks', style: text.bodyMedium)),
            Text('$count', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.buttonLabel,
    required this.onPressed,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: Theme.of(context).colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: text.titleMedium),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: text.bodySmall),
            const SizedBox(height: 16),
            FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ],
        ),
      ),
    );
  }
}

/// Drag the handle to reorder; tap the bin icon or swipe left to remove
/// (both offer Undo).
///
/// Every row is keyed by its symbol and reads prices straight from the shared
/// feed, so after a reorder each row is still bound to its own stock, and two
/// watchlists holding the same stock show identical live prices.
class _StockList extends ConsumerWidget {
  const _StockList({required this.watchlist});

  final Watchlist watchlist;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final feed = ref.watch(marketFeedProvider);
    final notifier = ref.read(watchlistProvider.notifier);
    final theme = Theme.of(context);

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: watchlist.symbols.length,
      onReorder: (oldIndex, newIndex) => notifier.reorder(watchlist.id, oldIndex, newIndex),
      itemBuilder: (context, index) {
        final symbol = watchlist.symbols[index];
        final stock = stockBySymbol(symbol);
        final messenger = ScaffoldMessenger.of(context);
        final key = ValueKey('${watchlist.id}/$symbol');

        if (stock == null) return SizedBox(key: key); // unknown symbol: render nothing

        void remove() {
          notifier.removeSymbol(watchlist.id, symbol);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('$symbol removed'),
                action: SnackBarAction(
                  label: 'Undo',
                  onPressed: () => notifier.insertSymbol(watchlist.id, symbol, index),
                ),
              ),
            );
        }

        return Dismissible(
          key: key,
          direction: DismissDirection.endToStart,
          background: Container(
            color: kLoss,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          onDismissed: (_) => remove(),
          child: Material(
            color: theme.colorScheme.surface,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: theme.dividerColor, width: 0.5)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: QuoteTile(
                      key: ValueKey(symbol),
                      stock: stock,
                      quote: feed.quoteOf(symbol),
                      onTap: () => TicketScreen.open(context, symbol),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Remove from watchlist',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.delete_outline, size: 22),
                    onPressed: remove,
                  ),
                  ReorderableDragStartListener(
                    index: index,
                    child: const Padding(
                      padding: EdgeInsets.fromLTRB(4, 12, 12, 12),
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}