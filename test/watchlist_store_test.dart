import 'package:flutter_test/flutter_test.dart';
import 'package:trading_021/core/storage.dart';
import 'package:trading_021/state/watchlist_store.dart';

void main() {
  late MemoryStore store;
  late WatchlistStore w;

  setUp(() async {
    store = MemoryStore();
    w = WatchlistStore(store);
    await w.load();
  });

  test('seeds a default watchlist on first launch', () {
    expect(w.lists, hasLength(1));
    expect(w.lists.first.symbols, isNotEmpty);
  });

  test('name validation', () {
    expect(WatchlistStore.validateName('  '), isNotNull);
    expect(WatchlistStore.validateName('Banks', taken: ['banks']), isNotNull);
    expect(WatchlistStore.validateName('Banks'), isNull);
  });

  test('create, rename, delete', () async {
    final l = await w.create('Banks');
    await w.rename(l.id, 'PSU Banks');
    expect(w.byId(l.id)!.name, 'PSU Banks');
    await w.delete(l.id);
    expect(w.byId(l.id), isNull);
  });

  test('add ignores duplicates and unknown symbols', () async {
    final l = await w.create('X');
    await w.addSymbols(l.id, ['SBIN', 'SBIN', 'NOPE', 'ITC']);
    expect(w.byId(l.id)!.symbols, ['SBIN', 'ITC']);
  });

  test('reorder uses ReorderableListView index semantics', () async {
    final l = await w.create('R');
    await w.addSymbols(l.id, ['SBIN', 'ITC', 'LT']);
    await w.reorder(l.id, 0, 3); // drag first to the end
    expect(w.byId(l.id)!.symbols, ['ITC', 'LT', 'SBIN']);
    await w.reorder(l.id, 2, 0);
    expect(w.byId(l.id)!.symbols, ['SBIN', 'ITC', 'LT']);
  });

  test('persists across restarts', () async {
    final l = await w.create('Keep');
    await w.addSymbols(l.id, ['TCS']);
    final again = WatchlistStore(store);
    await again.load();
    expect(again.byId(l.id)!.symbols, ['TCS']);
  });
}
