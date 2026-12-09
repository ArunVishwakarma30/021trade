import '../entities/watchlist.dart';

abstract class WatchlistRepository {
  /// All watchlists in creation order, each with symbols ordered by position.
  Future<List<Watchlist>> getWatchlists();

  /// Creates an empty watchlist and returns it with its generated id.
  Future<Watchlist> createWatchlist(String name);

  Future<void> renameWatchlist(int id, String name);

  /// Deletes the watchlist and all of its stocks.
  Future<void> deleteWatchlist(int id);

  /// Inserts [symbol] at [position], shifting later stocks down.
  /// Does nothing if the symbol is already in the list.
  Future<void> addStock(int watchlistId, String symbol, int position);

  /// Removes [symbol] and closes the gap in positions.
  Future<void> removeStock(int watchlistId, String symbol);

  /// Rewrites positions so they match [orderedSymbols].
  Future<void> reorderStocks(int watchlistId, List<String> orderedSymbols);
}
