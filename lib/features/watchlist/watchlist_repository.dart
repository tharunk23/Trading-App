import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/stock_catalog.dart';

import '../../domain/models/watchlist.dart';

/// Saves all watchlists (names, order, contents, selection) as one JSON blob.
class WatchlistRepository {
  WatchlistRepository(this._prefs);

  static const _key = 'watchlists_v1';
  final SharedPreferences _prefs;

  WatchlistState load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return WatchlistState.initial();
    try {
      final loaded = WatchlistState.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      // Drop symbols that are no longer in the catalog instead of crashing later.
      return WatchlistState(
        lists: [
          for (final l in loaded.lists)
            l.copyWith(symbols: l.symbols.where((s) => stockBySymbol(s) != null).toList()),
        ],
        selectedId: loaded.selectedId,
      );
    } catch (e) {
      debugPrint('WatchlistRepository: could not read saved watchlists ($e)');
      return WatchlistState.initial();
    }
  }

  Future<void> save(WatchlistState state) async {
    final ok = await _prefs.setString(_key, jsonEncode(state.toJson()));
    if (!ok) throw StateError('Failed to persist watchlists');
  }
}
