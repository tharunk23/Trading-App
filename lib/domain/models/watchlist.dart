import 'dart:math' as math;

/// A named, ordered list of stock symbols.
class Watchlist {
  const Watchlist({required this.id, required this.name, this.symbols = const []});

  final String id;
  final String name;
  final List<String> symbols;

  Watchlist copyWith({String? name, List<String>? symbols}) =>
      Watchlist(id: id, name: name ?? this.name, symbols: symbols ?? this.symbols);

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'symbols': symbols};

  factory Watchlist.fromJson(Map<String, dynamic> json) => Watchlist(
        id: json['id'] as String,
        name: json['name'] as String,
        symbols: List<String>.from(json['symbols'] as List),
      );
}

const int kMaxWatchlistNameLength = 24;

/// Returns an error message, or null if [raw] is a valid name.
String? validateWatchlistName(String raw, Iterable<Watchlist> lists, {String? excludeId}) {
  final name = raw.trim();
  if (name.isEmpty) return 'Enter a name';
  if (name.length > kMaxWatchlistNameLength) {
    return 'Use $kMaxWatchlistNameLength characters or fewer';
  }
  final clash = lists.any((l) => l.id != excludeId && l.name.toLowerCase() == name.toLowerCase());
  return clash ? 'A watchlist with this name already exists' : null;
}

String nextDefaultWatchlistName(Iterable<Watchlist> lists) {
  final names = lists.map((l) => l.name.toLowerCase()).toSet();
  var i = lists.length + 1;
  while (names.contains('watchlist $i')) {
    i++;
  }
  return 'Watchlist $i';
}

/// All watchlists plus which one is selected. Immutable; every operation
/// returns a new state, so the logic is pure and easy to test.
class WatchlistState {
  const WatchlistState({this.lists = const [], this.selectedId});

  factory WatchlistState.initial() => const WatchlistState(
        lists: [Watchlist(id: 'default', name: 'Watchlist 1')],
        selectedId: 'default',
      );

  final List<Watchlist> lists;
  final String? selectedId;

  /// The selected list, falling back to the first one; null if there are none.
  Watchlist? get selected {
    for (final l in lists) {
      if (l.id == selectedId) return l;
    }
    return lists.isEmpty ? null : lists.first;
  }

  WatchlistState select(String id) =>
      lists.any((l) => l.id == id) ? WatchlistState(lists: lists, selectedId: id) : this;

  WatchlistState create(Watchlist list) =>
      WatchlistState(lists: [...lists, list], selectedId: list.id);

  WatchlistState rename(String id, String name) => _update(id, (l) => l.copyWith(name: name));

  WatchlistState delete(String id) {
    final remaining = lists.where((l) => l.id != id).toList();
    final keep = remaining.any((l) => l.id == selectedId);
    return WatchlistState(
      lists: remaining,
      selectedId: keep ? selectedId : (remaining.isEmpty ? null : remaining.first.id),
    );
  }

  /// Appends symbols, skipping ones already in the list.
  WatchlistState addSymbols(String id, Iterable<String> symbols) => _update(id, (l) {
        final next = [...l.symbols];
        for (final s in symbols) {
          if (!next.contains(s)) next.add(s);
        }
        return l.copyWith(symbols: next);
      });

  WatchlistState removeSymbol(String id, String symbol) =>
      _update(id, (l) => l.copyWith(symbols: l.symbols.where((s) => s != symbol).toList()));

  /// Puts a symbol back at [index] (used by "Undo" after a swipe-remove).
  WatchlistState insertSymbol(String id, String symbol, int index) => _update(id, (l) {
        final next = l.symbols.where((s) => s != symbol).toList();
        next.insert(math.max(0, math.min(index, next.length)), symbol);
        return l.copyWith(symbols: next);
      });

  /// Same index semantics as Flutter's ReorderableListView.onReorder.
  WatchlistState reorder(String id, int oldIndex, int newIndex) => _update(id, (l) {
        if (oldIndex < 0 || oldIndex >= l.symbols.length) return l;
        final next = [...l.symbols];
        var target = newIndex;
        if (target > oldIndex) target -= 1;
        final item = next.removeAt(oldIndex);
        next.insert(math.max(0, math.min(target, next.length)), item);
        return l.copyWith(symbols: next);
      });

  WatchlistState _update(String id, Watchlist Function(Watchlist) change) => WatchlistState(
        lists: [for (final l in lists) l.id == id ? change(l) : l],
        selectedId: selectedId,
      );

  Map<String, dynamic> toJson() => {
        'selectedId': selectedId,
        'lists': lists.map((l) => l.toJson()).toList(),
      };

  factory WatchlistState.fromJson(Map<String, dynamic> json) => WatchlistState(
        lists: (json['lists'] as List)
            .cast<Map<String, dynamic>>()
            .map(Watchlist.fromJson)
            .toList(),
        selectedId: json['selectedId'] as String?,
      );
}
