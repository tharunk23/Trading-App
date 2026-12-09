import 'dart:ui' show FontFeature;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/models/quote.dart';
import '../../domain/models/stock.dart';

/// One dense price row: symbol/name on the left, LTP + change on the right.
///
/// It listens to a single symbol's quote, so only this row rebuilds on a tick.
/// The flash is a separate animation that repaints a background layer only;
/// the text subtree is passed as `child` and is not rebuilt per animation frame.
class QuoteTile extends StatefulWidget {
  const QuoteTile({super.key, required this.stock, required this.quote, this.onTap});

  final Stock stock;
  final ValueListenable<Quote> quote;
  final VoidCallback? onTap;

  @override
  State<QuoteTile> createState() => _QuoteTileState();
}

class _QuoteTileState extends State<QuoteTile> with SingleTickerProviderStateMixin {
  // value: 1 => animation finished => fully transparent (no flash on first paint)
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
    value: 1,
  );
  PriceDirection _direction = PriceDirection.flat;

  @override
  void initState() {
    super.initState();
    widget.quote.addListener(_onTick);
  }

  @override
  void didUpdateWidget(QuoteTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.quote != widget.quote) {
      oldWidget.quote.removeListener(_onTick);
      widget.quote.addListener(_onTick);
    }
  }

  @override
  void dispose() {
    widget.quote.removeListener(_onTick);
    _flash.dispose();
    super.dispose();
  }

  void _onTick() {
    final dir = widget.quote.value.direction;
    if (dir == PriceDirection.flat) return;
    _direction = dir;
    _flash.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: InkWell(
        onTap: widget.onTap,
        child: AnimatedBuilder(
          animation: _flash,
          child: ValueListenableBuilder<Quote>(
            valueListenable: widget.quote,
            builder: (context, q, _) => _Content(stock: widget.stock, quote: q),
          ),
          builder: (context, child) {
            final base = _direction == PriceDirection.up ? kGain : kLoss;
            final alpha = (1 - _flash.value) * 0.28;
            return ColoredBox(color: base.withValues(alpha: alpha), child: child);
          },
        ),
      ),
    );
  }
}

class _Content extends StatelessWidget {
  const _Content({required this.stock, required this.quote});

  final Stock stock;
  final Quote quote;

  static const _tabular = [FontFeature.tabularFigures()];

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final color = quote.isGain ? kGain : kLoss;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(stock.symbol,
                    style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                Text(stock.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: text.bodySmall),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(formatInr(quote.ltp),
                  style: text.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600, fontFeatures: _tabular)),
              Text(
                '${formatSigned(quote.change)}  (${formatPercent(quote.changePercent)})',
                style: text.bodySmall?.copyWith(color: color, fontFeatures: _tabular),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
