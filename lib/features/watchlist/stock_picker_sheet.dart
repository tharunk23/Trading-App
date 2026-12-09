import 'package:flutter/material.dart';

import '../../data/stock_catalog.dart';

/// Bottom sheet listing the 10 available stocks. Stocks already in the
/// watchlist are shown checked and disabled. Resolves to the newly picked
/// symbols (in catalog order), or null if dismissed.
Future<Set<String>?> showStockPicker(BuildContext context, {required Set<String> existing}) {
  return showModalBottomSheet<Set<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _StockPickerSheet(existing: existing),
  );
}

class _StockPickerSheet extends StatefulWidget {
  const _StockPickerSheet({required this.existing});

  final Set<String> existing;

  @override
  State<_StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<_StockPickerSheet> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final allAdded = kStocks.every((s) => widget.existing.contains(s.symbol));

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Add stocks', style: text.titleMedium),
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final stock in kStocks)
                  CheckboxListTile(
                    value: widget.existing.contains(stock.symbol) ||
                        _picked.contains(stock.symbol),
                    onChanged: widget.existing.contains(stock.symbol)
                        ? null
                        : (checked) => setState(() {
                              if (checked ?? false) {
                                _picked.add(stock.symbol);
                              } else {
                                _picked.remove(stock.symbol);
                              }
                            }),
                    title: Text(stock.symbol,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(widget.existing.contains(stock.symbol)
                        ? 'Already in this watchlist'
                        : stock.name),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
              onPressed: _picked.isEmpty
                  ? null
                  : () => Navigator.of(context).pop(
                        {for (final s in kStocks) if (_picked.contains(s.symbol)) s.symbol},
                      ),
              child: Text(allAdded
                  ? 'All stocks added'
                  : _picked.isEmpty
                      ? 'Select stocks'
                      : 'Add ${_picked.length}'),
            ),
          ),
        ],
      ),
    );
  }
}