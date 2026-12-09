import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/market/market_feed.dart';
import '../data/market/mock_market_feed.dart';
import '../data/portfolio_repository.dart';
import '../data/stock_catalog.dart';

/// The single source of price data for the whole app.
final marketFeedProvider = Provider<MarketFeed>((ref) {
  final feed = MockMarketFeed(stocks: kStocks)..start();
  ref.onDispose(feed.dispose);
  return feed;
});

/// Overridden in main() (and in tests) with the real instance.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Override sharedPreferencesProvider in main()'),
);

final portfolioRepositoryProvider = Provider<PortfolioRepository>(
  (ref) => PortfolioRepository(ref.watch(sharedPreferencesProvider)),
);
