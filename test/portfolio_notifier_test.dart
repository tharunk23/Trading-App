import 'package:decimal/decimal.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/providers.dart';
import 'package:trading_app/data/market/mock_market_feed.dart';
import 'package:trading_app/data/stock_catalog.dart';
import 'package:trading_app/domain/models/order.dart';
import 'package:trading_app/features/portfolio/portfolio_notifier.dart';

/// A container with an unstarted feed, so LTPs stay at their base prices
/// (RELIANCE 2945.60, TCS 4120.30) and tests are deterministic.
ProviderContainer _container(SharedPreferences prefs) {
  final c = ProviderContainer(overrides: [
    sharedPreferencesProvider.overrideWithValue(prefs),
    marketFeedProvider.overrideWithValue(MockMarketFeed(stocks: kStocks, seed: 1)),
  ]);
  addTearDown(c.dispose);
  return c;
}

Future<SharedPreferences> _freshPrefs() async {
  SharedPreferences.setMockInitialValues(<String, Object>{});
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buy executes at the LTP, updates wallet + holding + history', () async {
    final c = _container(await _freshPrefs());

    final r = await c.read(portfolioProvider.notifier).placeOrder(
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantityText: '10',
        );

    expect(r.isSuccess, isTrue);
    final s = c.read(portfolioProvider);
    expect(s.balance, Decimal.parse('970544')); // 1,000,000 - 10 x 2945.60
    expect(s.holdings['RELIANCE']!.quantity, 10);
    expect(s.orders.single.price, Decimal.parse('2945.6'));
  });

  test('wallet, holdings and orders survive an app restart', () async {
    final prefs = await _freshPrefs();
    final first = _container(prefs);
    await first.read(portfolioProvider.notifier).placeOrder(
          symbol: 'RELIANCE',
          side: OrderSide.buy,
          quantityText: '10',
        );

    final restarted = _container(prefs); // new container, same storage
    final s = restarted.read(portfolioProvider);
    expect(s.balance, Decimal.parse('970544'));
    expect(s.holdings['RELIANCE']!.quantity, 10);
    expect(s.orders.length, 1);
  });

  test('blocked orders change nothing', () async {
    final c = _container(await _freshPrefs());
    final n = c.read(portfolioProvider.notifier);

    final tooBig = await n.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantityText: '300');
    final oversell = await n.placeOrder(symbol: 'TCS', side: OrderSide.sell, quantityText: '1');
    final fractional = await n.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantityText: '1.5');

    expect(tooBig.isSuccess, isFalse); // 300 x 4120.30 > 10,00,000
    expect(oversell.isSuccess, isFalse);
    expect(fractional.isSuccess, isFalse);

    final s = c.read(portfolioProvider);
    expect(s.balance, Decimal.parse('1000000'));
    expect(s.holdings, isEmpty);
    expect(s.orders, isEmpty);
  });

  test('selling everything removes the holding', () async {
    final c = _container(await _freshPrefs());
    final n = c.read(portfolioProvider.notifier);

    await n.placeOrder(symbol: 'TCS', side: OrderSide.buy, quantityText: '5');
    final r = await n.placeOrder(symbol: 'TCS', side: OrderSide.sell, quantityText: '5');

    expect(r.isSuccess, isTrue);
    expect(c.read(portfolioProvider).holdings, isEmpty);
    expect(c.read(portfolioProvider).balance, Decimal.parse('1000000')); // same LTP both ways
  });

  test('unknown symbol is rejected', () async {
    final c = _container(await _freshPrefs());
    final r = await c.read(portfolioProvider.notifier).placeOrder(
          symbol: 'NOPE',
          side: OrderSide.buy,
          quantityText: '1',
        );
    expect(r.isSuccess, isFalse);
  });
}
