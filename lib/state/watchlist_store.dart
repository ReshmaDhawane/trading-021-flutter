import 'package:flutter/foundation.dart';

import '../core/storage.dart';
import '../data/stocks.dart';
import '../models/watchlist.dart';

/// Owns all watchlists and persists every change.
class WatchlistStore extends ChangeNotifier {
  WatchlistStore(this._store);

  static const _key = 'watchlists.v1';
  final KeyValueStore _store;
  final List<Watchlist> _lists = [];
  int _idSeq = 0;

  List<Watchlist> get lists => List.unmodifiable(_lists);

  Watchlist? byId(String id) {
    for (final w in _lists) {
      if (w.id == id) return w;
    }
    return null;
  }

  Future<void> load() async {
    final json = await readJson(_store, _key);
    _lists.clear();
    if (json is List) {
      for (final item in json) {
        try {
          final w = Watchlist.fromJson((item as Map).cast<String, dynamic>());
          // Drop unknown symbols / duplicates that could come from older data.
          final seen = <String>{};
          w.symbols.retainWhere((s) => kStockBySymbol.containsKey(s) && seen.add(s));
          _lists.add(w);
        } catch (_) {
          // Skip a corrupt entry rather than losing every watchlist.
        }
      }
    }
    if (_lists.isEmpty) {
      _lists.add(Watchlist(id: _newId(), name: 'My Watchlist', symbols: ['RELIANCE', 'TCS', 'INFY']));
      await _save();
    }
    notifyListeners();
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}-${_idSeq++}';

  Future<void> _save() => writeJson(_store, _key, _lists.map((w) => w.toJson()).toList());

  static String? validateName(String name, {Iterable<String> taken = const []}) {
    final n = name.trim();
    if (n.isEmpty) return 'Name cannot be empty';
    if (n.length > 30) return 'Keep it under 30 characters';
    if (taken.any((t) => t.toLowerCase() == n.toLowerCase())) return 'A watchlist with this name exists';
    return null;
  }

  Future<Watchlist> create(String name) async {
    final w = Watchlist(id: _newId(), name: name.trim());
    _lists.add(w);
    await _save();
    notifyListeners();
    return w;
  }

  Future<void> rename(String id, String name) async {
    final w = byId(id);
    if (w == null) return;
    w.name = name.trim();
    await _save();
    notifyListeners();
  }

  Future<void> delete(String id) async {
    _lists.removeWhere((w) => w.id == id);
    await _save();
    notifyListeners();
  }

  /// Adds symbols that are not already in the list (keeps existing order).
  Future<void> addSymbols(String id, Iterable<String> symbols) async {
    final w = byId(id);
    if (w == null) return;
    for (final s in symbols) {
      if (kStockBySymbol.containsKey(s) && !w.symbols.contains(s)) w.symbols.add(s);
    }
    await _save();
    notifyListeners();
  }

  Future<void> removeSymbol(String id, String symbol) async {
    final w = byId(id);
    if (w == null) return;
    w.symbols.remove(symbol);
    await _save();
    notifyListeners();
  }

  /// [newIndex] follows ReorderableListView semantics (index before removal).
  Future<void> reorder(String id, int oldIndex, int newIndex) async {
    final w = byId(id);
    if (w == null) return;
    if (oldIndex < 0 || oldIndex >= w.symbols.length) return;
    if (newIndex > oldIndex) newIndex -= 1;
    final s = w.symbols.removeAt(oldIndex);
    w.symbols.insert(newIndex.clamp(0, w.symbols.length).toInt(), s);
    await _save();
    notifyListeners();
  }
}
