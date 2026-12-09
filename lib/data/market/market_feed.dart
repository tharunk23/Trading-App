import 'package:flutter/foundation.dart';

import '../../domain/models/quote.dart';

/// Contract for the app's single source of price data.
///
/// Each symbol exposes its own [ValueListenable], so a widget bound to one
/// symbol rebuilds only when *that* symbol ticks. The value always holds the
/// latest quote, so a screen that re-subscribes is never stale.
abstract class MarketFeed {
  List<String> get symbols;

  /// Live quote for [symbol]. Throws [ArgumentError] for unknown symbols.
  ValueListenable<Quote> quoteOf(String symbol);

  /// Ticks per second *per stock*. Changing it takes effect immediately.
  ValueListenable<double> get tickRate;
  void setTickRate(double ticksPerSecondPerStock);

  void start();
  void stop();
  void dispose();
}

extension MarketFeedX on MarketFeed {
  Quote latest(String symbol) => quoteOf(symbol).value;

  /// One Listenable that fires when any of [symbols] ticks (e.g. portfolio totals).
  Listenable quotesOf(Iterable<String> symbols) =>
      Listenable.merge(symbols.map(quoteOf).toList());
}
