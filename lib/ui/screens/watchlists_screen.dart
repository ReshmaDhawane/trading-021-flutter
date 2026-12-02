import 'package:flutter/material.dart';

import '../../app_scope.dart';
import '../../data/stocks.dart';
import '../../models/watchlist.dart';
import '../../state/watchlist_store.dart';
import '../widgets/price_widgets.dart';
import 'order_ticket_screen.dart';

class WatchlistsScreen extends StatefulWidget {
  const WatchlistsScreen({super.key});

  @override
  State<WatchlistsScreen> createState() => _WatchlistsScreenState();
}

class _WatchlistsScreenState extends State<WatchlistsScreen> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context).watchlists;
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final lists = store.lists;
        var selected = _selectedId == null ? null : store.byId(_selectedId!);
        selected ??= lists.isEmpty ? null : lists.first;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Watchlists'),
            actions: [
              IconButton(
                tooltip: 'New watchlist',
                icon: const Icon(Icons.playlist_add),
                onPressed: () => _create(store),
              ),
              if (selected != null)
                PopupMenuButton<String>(
                  onSelected: (v) {
                    if (v == 'rename') _rename(store, selected!);
                    if (v == 'delete') _delete(store, selected!);
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'rename', child: Text('Rename')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
            ],
            bottom: lists.isEmpty
                ? null
                : PreferredSize(
                    preferredSize: const Size.fromHeight(48),
                    child: SizedBox(
                      height: 48,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final w in lists)
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('${w.name} (${w.symbols.length})'),
                                selected: w.id == selected?.id,
                                onSelected: (_) => setState(() => _selectedId = w.id),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
          ),
          floatingActionButton: selected == null
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _pickStocks(store, selected!),
                  icon: const Icon(Icons.add),
                  label: const Text('Add stocks'),
                ),
          body: selected == null
              ? EmptyState(
                  icon: Icons.bookmarks_outlined,
                  title: 'No watchlists yet',
                  message: 'Create a watchlist to track stocks.',
                  action: FilledButton(onPressed: () => _create(store), child: const Text('Create watchlist')),
                )
              : _WatchlistBody(watchlist: selected, store: store),
        );
      },
    );
  }

  Future<void> _create(WatchlistStore store) async {
    final name = await _askName(context, title: 'New watchlist', taken: store.lists.map((w) => w.name));
    if (name == null) return;
    final w = await store.create(name);
    if (mounted) setState(() => _selectedId = w.id);
  }

  Future<void> _rename(WatchlistStore store, Watchlist w) async {
    final name = await _askName(
      context,
      title: 'Rename watchlist',
      initial: w.name,
      taken: store.lists.where((x) => x.id != w.id).map((x) => x.name),
    );
    if (name != null) await store.rename(w.id, name);
  }

  Future<void> _delete(WatchlistStore store, Watchlist w) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${w.name}"?'),
        content: const Text('This removes the watchlist and its stocks. Holdings are not affected.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok == true) {
      await store.delete(w.id);
      if (mounted) setState(() => _selectedId = null);
    }
  }

  Future<void> _pickStocks(WatchlistStore store, Watchlist w) async {
    final picked = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => StockPickerSheet(alreadyAdded: w.symbols.toSet()),
    );
    if (picked != null && picked.isNotEmpty) await store.addSymbols(w.id, picked);
  }
}

class _WatchlistBody extends StatelessWidget {
  const _WatchlistBody({required this.watchlist, required this.store});
  final Watchlist watchlist;
  final WatchlistStore store;

  @override
  Widget build(BuildContext context) {
    final symbols = watchlist.symbols;
    if (symbols.isEmpty) {
      return const EmptyState(
        icon: Icons.playlist_add,
        title: 'This watchlist is empty',
        message: 'Tap "Add stocks" to pick from the 10 available stocks.',
      );
    }
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      buildDefaultDragHandles: false,
      itemCount: symbols.length,
      onReorder: (from, to) => store.reorder(watchlist.id, from, to),
      itemBuilder: (context, i) {
        final symbol = symbols[i];
        // Key by symbol (unique within a list) so the price binding moves with
        // the row on reorder and never shows another stock's ticks.
        return Dismissible(
          key: ValueKey('${watchlist.id}/$symbol'),
          direction: DismissDirection.endToStart,
          background: Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 20),
            color: kDown,
            child: const Icon(Icons.delete_outline, color: Colors.white),
          ),
          onDismissed: (_) => store.removeSymbol(watchlist.id, symbol),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              QuoteRow(
                symbol: symbol,
                onTap: () => OrderTicketScreen.open(context, symbol),
                leading: ReorderableDragStartListener(
                  index: i,
                  child: const Icon(Icons.drag_indicator, size: 20),
                ),
                trailing: IconButton(
                  tooltip: 'Remove $symbol',
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => store.removeSymbol(watchlist.id, symbol),
                ),
              ),
              const Divider(height: 1),
            ],
          ),
        );
      },
    );
  }
}

/// Multi-select picker for the 10 available stocks.
class StockPickerSheet extends StatefulWidget {
  const StockPickerSheet({super.key, required this.alreadyAdded});
  final Set<String> alreadyAdded;

  @override
  State<StockPickerSheet> createState() => _StockPickerSheetState();
}

class _StockPickerSheetState extends State<StockPickerSheet> {
  final Set<String> _picked = {};

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('Add stocks', style: TextStyle(fontWeight: FontWeight.w600)),
            trailing: FilledButton(
              onPressed: _picked.isEmpty ? null : () => Navigator.pop(context, _picked),
              child: Text(_picked.isEmpty ? 'Add' : 'Add ${_picked.length}'),
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final s in kStocks)
                  CheckboxListTile(
                    dense: true,
                    value: widget.alreadyAdded.contains(s.symbol) || _picked.contains(s.symbol),
                    onChanged: widget.alreadyAdded.contains(s.symbol)
                        ? null
                        : (v) => setState(() => v == true ? _picked.add(s.symbol) : _picked.remove(s.symbol)),
                    title: Text(s.symbol),
                    subtitle: Text(widget.alreadyAdded.contains(s.symbol) ? '${s.name} • already added' : s.name),
                    secondary: FlashingPrice(symbol: s.symbol),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<String?> _askName(BuildContext context,
    {required String title, String initial = '', Iterable<String> taken = const []}) {
  final ctrl = TextEditingController(text: initial);
  String? error;
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        void submit() {
          final e = WatchlistStore.validateName(ctrl.text, taken: taken);
          if (e != null) {
            setState(() => error = e);
            return;
          }
          Navigator.pop(ctx, ctrl.text.trim());
        }

        return AlertDialog(
          title: Text(title),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            maxLength: 30,
            decoration: InputDecoration(hintText: 'e.g. Banks', errorText: error),
            onSubmitted: (_) => submit(),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
            FilledButton(onPressed: submit, child: const Text('Save')),
          ],
        );
      },
    ),
  );
}
