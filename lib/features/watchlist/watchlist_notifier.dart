import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/stock_catalog.dart';
import '../../data/watchlist_repository.dart';
import '../../domain/models/watchlist.dart';

final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => WatchlistRepository(ref.watch(sharedPreferencesProvider)),
);

final watchlistProvider =
    NotifierProvider<WatchlistNotifier, WatchlistState>(WatchlistNotifier.new);

class WatchlistNotifier extends Notifier<WatchlistState> {
  @override
  WatchlistState build() => ref.read(watchlistRepositoryProvider).load();

  /// Returns an error message, or null on success.
  String? create(String rawName) {
    final error = validateWatchlistName(rawName, state.lists);
    if (error != null) return error;
    _commit(state.create(Watchlist(id: _newId(), name: rawName.trim())));
    return null;
  }

  /// Returns an error message, or null on success.
  String? rename(String id, String rawName) {
    final error = validateWatchlistName(rawName, state.lists, excludeId: id);
    if (error != null) return error;
    _commit(state.rename(id, rawName.trim()));
    return null;
  }

  void delete(String id) => _commit(state.delete(id));

  void select(String id) {
    final next = state.select(id);
    if (!identical(next, state)) _commit(next);
  }

  void addSymbols(String id, Iterable<String> symbols) => _commit(
        state.addSymbols(id, symbols.where((s) => stockBySymbol(s) != null)),
      );

  void removeSymbol(String id, String symbol) => _commit(state.removeSymbol(id, symbol));

  void insertSymbol(String id, String symbol, int index) =>
      _commit(state.insertSymbol(id, symbol, index));

  void reorder(String id, int oldIndex, int newIndex) =>
      _commit(state.reorder(id, oldIndex, newIndex));

  void _commit(WatchlistState next) {
    state = next;
    ref.read(watchlistRepositoryProvider).save(next).catchError((Object e) {
      debugPrint('WatchlistNotifier: save failed ($e)');
    });
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();
}
