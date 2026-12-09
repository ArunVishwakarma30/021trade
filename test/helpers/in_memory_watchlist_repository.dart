import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/features/watchlist/domain/repositories/watchlist_repository.dart';

/// Synchronous-ish fake for widget tests (sqflite I/O can't run in fakeAsync).
class InMemoryWatchlistRepository implements WatchlistRepository {
  InMemoryWatchlistRepository([List<Watchlist> initial = const []]) {
    for (final w in initial) {
      _lists[w.id] = w;
      if (w.id >= _nextId) _nextId = w.id + 1;
    }
  }

  final Map<int, Watchlist> _lists = {};
  int _nextId = 1;

  @override
  Future<List<Watchlist>> getWatchlists() async => _lists.values.toList();

  @override
  Future<Watchlist> createWatchlist(String name) async =>
      _lists[_nextId] = Watchlist(id: _nextId++, name: name);

  @override
  Future<void> renameWatchlist(int id, String name) async =>
      _lists[id] = _lists[id]!.copyWith(name: name);

  @override
  Future<void> deleteWatchlist(int id) async => _lists.remove(id);

  @override
  Future<void> addStock(int watchlistId, String symbol, int position) async {
    final w = _lists[watchlistId]!;
    if (w.symbols.contains(symbol)) return;
    _lists[watchlistId] = w.copyWith(
      symbols: [...w.symbols]
        ..insert(position.clamp(0, w.symbols.length), symbol),
    );
  }

  @override
  Future<void> removeStock(int watchlistId, String symbol) async {
    final w = _lists[watchlistId]!;
    _lists[watchlistId] = w.copyWith(
      symbols: w.symbols.where((s) => s != symbol).toList(),
    );
  }

  @override
  Future<void> reorderStocks(
    int watchlistId,
    List<String> orderedSymbols,
  ) async => _lists[watchlistId] = _lists[watchlistId]!.copyWith(
    symbols: orderedSymbols,
  );
}
