import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_helper.dart';
import '../../domain/entities/watchlist.dart';
import '../../domain/repositories/watchlist_repository.dart';

const _lists = DatabaseHelper.watchlistsTable;
const _stocks = DatabaseHelper.watchlistStocksTable;

/// SQLite-backed [WatchlistRepository]. Stock order is kept in a 0-based,
/// gap-free `position` column per watchlist.
class WatchlistRepositoryImpl implements WatchlistRepository {
  WatchlistRepositoryImpl(DatabaseHelper helper)
    : _db = (() => helper.database);

  /// Uses an already-open database (e.g. in-memory via sqflite_common_ffi).
  @visibleForTesting
  WatchlistRepositoryImpl.withDatabase(Database database)
    : _db = (() async => database);

  final Future<Database> Function() _db;

  @override
  Future<List<Watchlist>> getWatchlists() async {
    final db = await _db();
    // Two queries total (not one per watchlist), grouped in memory below.
    final lists = await db.query(_lists, orderBy: 'id');
    final stocks = await db.query(
      _stocks,
      columns: ['watchlist_id', 'symbol'],
      orderBy: 'watchlist_id, position',
    );

    final symbolsById = <int, List<String>>{};
    for (final row in stocks) {
      symbolsById
          .putIfAbsent(row['watchlist_id']! as int, () => [])
          .add(row['symbol']! as String);
    }
    return [
      for (final row in lists)
        Watchlist(
          id: row['id']! as int,
          name: row['name']! as String,
          symbols: symbolsById[row['id']] ?? const [],
        ),
    ];
  }

  @override
  Future<Watchlist> createWatchlist(String name) async {
    final db = await _db();
    final id = await db.insert(_lists, {'name': name});
    return Watchlist(id: id, name: name);
  }

  @override
  Future<void> renameWatchlist(int id, String name) async {
    final db = await _db();
    await db.update(_lists, {'name': name}, where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<void> deleteWatchlist(int id) async {
    final db = await _db();
    await db.transaction((txn) async {
      // Explicit, in case foreign keys are disabled on this connection.
      await txn.delete(_stocks, where: 'watchlist_id = ?', whereArgs: [id]);
      await txn.delete(_lists, where: 'id = ?', whereArgs: [id]);
    });
  }

  @override
  Future<void> addStock(int watchlistId, String symbol, int position) async {
    final db = await _db();
    await db.transaction((txn) async {
      final existing = await txn.query(
        _stocks,
        columns: ['id'],
        where: 'watchlist_id = ? AND symbol = ?',
        whereArgs: [watchlistId, symbol],
      );
      if (existing.isNotEmpty) return; // already in the list: no-op

      final count =
          Sqflite.firstIntValue(
            await txn.rawQuery(
              'SELECT COUNT(*) FROM $_stocks WHERE watchlist_id = ?',
              [watchlistId],
            ),
          ) ??
          0;
      final pos = position.clamp(0, count);
      // Make room: shift everything at or after [pos] down by one.
      await txn.rawUpdate(
        'UPDATE $_stocks SET position = position + 1 '
        'WHERE watchlist_id = ? AND position >= ?',
        [watchlistId, pos],
      );
      await txn.insert(_stocks, {
        'watchlist_id': watchlistId,
        'symbol': symbol,
        'position': pos,
      });
    });
  }

  @override
  Future<void> removeStock(int watchlistId, String symbol) async {
    final db = await _db();
    await db.transaction((txn) async {
      final rows = await txn.query(
        _stocks,
        columns: ['position'],
        where: 'watchlist_id = ? AND symbol = ?',
        whereArgs: [watchlistId, symbol],
      );
      if (rows.isEmpty) return;
      final pos = rows.first['position']! as int;
      await txn.delete(
        _stocks,
        where: 'watchlist_id = ? AND symbol = ?',
        whereArgs: [watchlistId, symbol],
      );
      // Close the gap left by the removed row.
      await txn.rawUpdate(
        'UPDATE $_stocks SET position = position - 1 '
        'WHERE watchlist_id = ? AND position > ?',
        [watchlistId, pos],
      );
    });
  }

  @override
  Future<void> reorderStocks(
    int watchlistId,
    List<String> orderedSymbols,
  ) async {
    final db = await _db();
    await db.transaction((txn) async {
      // Rewrite every position in one batch; simpler and safer than moving
      // a single row when the UI already knows the full new order.
      final batch = txn.batch();
      for (var i = 0; i < orderedSymbols.length; i++) {
        batch.update(
          _stocks,
          {'position': i},
          where: 'watchlist_id = ? AND symbol = ?',
          whereArgs: [watchlistId, orderedSymbols[i]],
        );
      }
      await batch.commit(noResult: true);
    });
  }
}
