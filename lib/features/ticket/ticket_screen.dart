import 'dart:ui' show FontFeature;

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../core/money.dart';
import '../../../core/theme.dart';
import '../../../data/stock_catalog.dart';
import '../../../domain/models/order.dart';
import '../../../domain/models/quote.dart';
import '../../../domain/models/stock.dart';
import '../../../domain/models/portfolio.dart';
import '../../../domain/order_validation.dart';
import '../../../shared/widgets/info_row.dart';
import '../portfolio/portfolio_notifier.dart';
import 'order_confirmation_screen.dart';

/// Market-order ticket for one stock.
///
/// The form listens to that stock's live quote, so the price, the projected
/// order value and the validation (balance check) all update as ticks arrive.
class TicketScreen extends ConsumerStatefulWidget {
  const TicketScreen({super.key, required this.symbol, this.initialSide = OrderSide.buy});

  final String symbol;
  final OrderSide initialSide;

  static Future<void> open(
    BuildContext context,
    String symbol, {
    OrderSide side = OrderSide.buy,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => TicketScreen(symbol: symbol, initialSide: side)),
    );
  }

  @override
  ConsumerState<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends ConsumerState<TicketScreen> {
  final _qty = TextEditingController();
  late OrderSide _side = widget.initialSide;
  bool _submitting = false;

  @override
  void dispose() {
    _qty.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);

    // The notifier re-validates and fills at the LTP at this exact moment.
    final result = await ref.read(portfolioProvider.notifier).placeOrder(
          symbol: widget.symbol,
          side: _side,
          quantityText: _qty.text,
        );
    if (!mounted) return;

    final order = result.order;
    if (order == null) {
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(result.error ?? 'Order failed')));
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => OrderConfirmationScreen(order: order)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stock = stockBySymbol(widget.symbol);
    if (stock == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text('Unknown stock: ${widget.symbol}')),
      );
    }

    final feed = ref.watch(marketFeedProvider);
    final portfolio = ref.watch(portfolioProvider);
    final isBuy = _side == OrderSide.buy;

    return Scaffold(
      appBar: AppBar(title: Text('${isBuy ? 'Buy' : 'Sell'} ${stock.symbol}')),
      body: SafeArea(
        child: ValueListenableBuilder<Quote>(
          valueListenable: feed.quoteOf(stock.symbol),
          builder: (context, quote, _) => _buildForm(context, stock, quote, portfolio),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context, Stock stock, Quote quote, Portfolio portfolio) {
    final text = Theme.of(context).textTheme;
    final isBuy = _side == OrderSide.buy;
    final accent = isBuy ? kGain : kLoss;
    final changeColor = quote.isGain ? kGain : kLoss;
    const tabular = [FontFeature.tabularFigures()];

    final held = portfolio.heldQuantity(stock.symbol);
    final holding = portfolio.holdings[stock.symbol];

    // Re-evaluated on every tick: a price rise can make a Buy unaffordable.
    final check = validateOrder(
      side: _side,
      quantityText: _qty.text,
      price: quote.ltp,
      balance: portfolio.balance,
      heldQuantity: held,
    );
    final qty = int.tryParse(_qty.text.trim());
    final Decimal? value = (qty != null && qty > 0) ? quote.ltp * Decimal.fromInt(qty) : null;
    final showError = _qty.text.trim().isNotEmpty && !check.isValid;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(stock.symbol,
                        style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                    Text(stock.name, style: text.bodySmall),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(formatInr(quote.ltp),
                      style: text.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w700, fontFeatures: tabular)),
                  Text(
                    '${formatSigned(quote.change)}  (${formatPercent(quote.changePercent)})',
                    style: text.bodySmall?.copyWith(color: changeColor, fontFeatures: tabular),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          SegmentedButton<OrderSide>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: OrderSide.buy, label: Text('Buy')),
              ButtonSegment(value: OrderSide.sell, label: Text('Sell')),
            ],
            selected: {_side},
            onSelectionChanged: (s) => setState(() => _side = s.first),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _qty,
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: 'Quantity',
              border: const OutlineInputBorder(),
              errorText: showError ? check.error : null,
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  InfoRow(label: 'Market price', value: formatInr(quote.ltp)),
                  InfoRow(
                    label: 'Order value',
                    value: value == null ? '—' : formatInr(value),
                  ),
                  const Divider(height: 16),
                  if (isBuy)
                    InfoRow(label: 'Available balance', value: formatInr(portfolio.balance))
                  else ...[
                    InfoRow(label: 'Shares held', value: '$held'),
                    if (holding != null)
                      InfoRow(label: 'Avg cost', value: formatInr(holding.avgCost)),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Market order · fills at the live price at the moment you submit.',
            style: text.bodySmall,
          ),
          const SizedBox(height: 20),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(52),
            ),
            onPressed: check.isValid && !_submitting ? _submit : null,
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text('${isBuy ? 'Buy' : 'Sell'} ${stock.symbol}'),
          ),
        ],
      ),
    );
  }
}