import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:trading_app/app/providers.dart';
import 'package:trading_app/domain/models/watchlist.dart';
import 'package:trading_app/features/watchlist/watchlist_notifier.dart';

WatchlistState _stateWith(List<String> symbols) => WatchlistState(
      lists: [Watchlist(id: 'a', name: 'A', symbols: symbols)],
      selectedId: 'a',
    );

ProviderContainer _container(SharedPreferences prefs) {
  final c = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
  addTearDown(c.dispose);
  return c;
}

Future<SharedPreferences> _prefs([Map<String, Object> initial = const {}]) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('WatchlistState', () {
    test('create selects the new list; delete falls back to another list', () {
      var s = WatchlistState.initial();
      s = s.create(const Watchlist(id: 'b', name: 'Banks'));
      expect(s.selected!.id, 'b');

      s = s.delete('b');
      expect(s.selected!.id, 'default');

      s = s.delete('default');
      expect(s.lists, isEmpty);
      expect(s.selected, isNull);
    });

    test('rename', () {
      final s = WatchlistState.initial().rename('default', 'Tech');
      expect(s.selected!.name, 'Tech');
    });

    test('addSymbols keeps order and skips duplicates', () {
      final s = _stateWith(['TCS']).addSymbols('a', ['INFY', 'TCS', 'SBIN']);
      expect(s.selected!.symbols, ['TCS', 'INFY', 'SBIN']);
    });

    test('reorder follows ReorderableListView semantics', () {
      final base = _stateWith(['A', 'B', 'C']);
      expect(base.reorder('a', 0, 3).selected!.symbols, ['B', 'C', 'A']); // drag A to the end
      expect(base.reorder('a', 2, 0).selected!.symbols, ['C', 'A', 'B']); // drag C to the top
      expect(base.reorder('a', 0, 1).selected!.symbols, ['A', 'B', 'C']); // no-op
    });

    test('remove then insert (undo) restores the original position', () {
      final base = _stateWith(['A', 'B', 'C']);
      final removed = base.removeSymbol('a', 'B');
      expect(removed.selected!.symbols, ['A', 'C']);
      expect(removed.insertSymbol('a', 'B', 1).selected!.symbols, ['A', 'B', 'C']);
    });

    test('name validation', () {
      final lists = [const Watchlist(id: 'a', name: 'Banks')];
      expect(validateWatchlistName('', lists), isNotNull);
      expect(validateWatchlistName('   ', lists), isNotNull);
      expect(validateWatchlistName('banks', lists), isNotNull); // case-insensitive duplicate
      expect(validateWatchlistName('banks', lists, excludeId: 'a'), isNull); // renaming itself
      expect(validateWatchlistName('x' * 25, lists), isNotNull);
      expect(validateWatchlistName(' IT ', lists), isNull);
    });

    test('next default name skips names that are taken', () {
      final lists = [
        const Watchlist(id: '1', name: 'Watchlist 1'),
        const Watchlist(id: '2', name: 'Watchlist 3'),
      ];
      expect(nextDefaultWatchlistName(lists), 'Watchlist 4');
    });
  });

  group('persistence', () {
    test('lists, contents and order survive an app restart', () async {
      final prefs = await _prefs();
      final first = _container(prefs);
      final n = first.read(watchlistProvider.notifier);

      expect(n.create('Banks'), isNull);
      final id = first.read(watchlistProvider).selected!.id;
      n.addSymbols(id, ['HDFCBANK', 'SBIN', 'AXISBANK']);
      n.reorder(id, 2, 0); // AXISBANK to the top
      n.removeSymbol(id, 'SBIN');
      await pumpEventQueue();

      final restarted = _container(prefs).read(watchlistProvider);
      expect(restarted.lists.map((l) => l.name), ['Watchlist 1', 'Banks']);
      expect(restarted.selected!.name, 'Banks');
      expect(restarted.selected!.symbols, ['AXISBANK', 'HDFCBANK']);
    });

    test('unknown symbols are ignored when adding and when loading', () async {
      final prefs = await _prefs({
        'watchlists_v1': jsonEncode({
          'selectedId': 'a',
          'lists': [
            {'id': 'a', 'name': 'A', 'symbols': ['TCS', 'FAKE']},
          ],
        }),
      });
      final c = _container(prefs);
      expect(c.read(watchlistProvider).selected!.symbols, ['TCS']);

      c.read(watchlistProvider.notifier).addSymbols('a', ['NOPE', 'ITC']);
      expect(c.read(watchlistProvider).selected!.symbols, ['TCS', 'ITC']);
    });

    test('corrupt saved data falls back to a default watchlist', () async {
      final prefs = await _prefs({'watchlists_v1': '{not valid json'});
      final s = _container(prefs).read(watchlistProvider);
      expect(s.lists.length, 1);
      expect(s.selected, isNotNull);
    });

    test('duplicate names are rejected by the notifier', () async {
      final c = _container(await _prefs());
      final n = c.read(watchlistProvider.notifier);
      expect(n.create('watchlist 1'), isNotNull);
      expect(c.read(watchlistProvider).lists.length, 1);
    });
  });
}
