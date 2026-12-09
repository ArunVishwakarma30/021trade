import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_app/core/database/database_helper.dart';
import 'package:test_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';

import '../../helpers/test_database.dart';

void main() {
  late Database db;
  late WatchlistRepositoryImpl repo;

  setUp(() async {
    db = await openTestDatabase();
    repo = WatchlistRepositoryImpl.withDatabase(db);
  });
  tearDown(() => db.close());

  Future<List<String>> symbolsOf(int id) async =>
      (await repo.getWatchlists()).firstWhere((w) => w.id == id).symbols;

  Future<List<int>> positionsOf(int id) async => [
    for (final r in await db.query(
      DatabaseHelper.watchlistStocksTable,
      where: 'watchlist_id = ?',
      whereArgs: [id],
      orderBy: 'position',
    ))
      r['position']! as int,
  ];

  test('create, rename, delete; fetch in creation order', () async {
    final a = await repo.createWatchlist('Tech');
    final b = await repo.createWatchlist('Banks');
    expect(a.id, isNot(b.id));
    expect((await repo.getWatchlists()).map((w) => w.name), ['Tech', 'Banks']);

    await repo.renameWatchlist(a.id, 'IT');
    expect((await repo.getWatchlists()).first.name, 'IT');

    await repo.deleteWatchlist(a.id);
    expect((await repo.getWatchlists()).map((w) => w.id), [b.id]);
  });

  test(
    'addStock inserts at position and shifts others; ignores duplicates',
    () async {
      final w = await repo.createWatchlist('W');
      await repo.addStock(w.id, 'TCS', 0);
      await repo.addStock(w.id, 'SBIN', 1);
      await repo.addStock(w.id, 'INFY', 1);
      await repo.addStock(w.id, 'ITC', 99); // clamped to end
      await repo.addStock(w.id, 'TCS', 0); // duplicate
      expect(await symbolsOf(w.id), ['TCS', 'INFY', 'SBIN', 'ITC']);
      expect(await positionsOf(w.id), [0, 1, 2, 3]);
    },
  );

  test('removeStock closes the gap', () async {
    final w = await repo.createWatchlist('W');
    for (final (i, s) in ['TCS', 'INFY', 'SBIN'].indexed) {
      await repo.addStock(w.id, s, i);
    }
    await repo.removeStock(w.id, 'INFY');
    await repo.removeStock(w.id, 'NOPE');
    expect(await symbolsOf(w.id), ['TCS', 'SBIN']);
    expect(await positionsOf(w.id), [0, 1]);
  });

  test('reorderStocks rewrites positions', () async {
    final w = await repo.createWatchlist('W');
    for (final (i, s) in ['TCS', 'INFY', 'SBIN'].indexed) {
      await repo.addStock(w.id, s, i);
    }
    await repo.reorderStocks(w.id, ['SBIN', 'TCS', 'INFY']);
    expect(await symbolsOf(w.id), ['SBIN', 'TCS', 'INFY']);
  });

  test('stocks are scoped per watchlist and deleted with it', () async {
    final a = await repo.createWatchlist('A');
    final b = await repo.createWatchlist('B');
    await repo.addStock(a.id, 'TCS', 0);
    await repo.addStock(b.id, 'TCS', 0);
    await repo.deleteWatchlist(a.id);
    expect(await symbolsOf(b.id), ['TCS']);
    expect(
      await db.query(
        DatabaseHelper.watchlistStocksTable,
        where: 'watchlist_id = ?',
        whereArgs: [a.id],
      ),
      isEmpty,
    );
  });

  test('foreign keys are enforced', () async {
    expect(
      () => db.insert(DatabaseHelper.watchlistStocksTable, {
        'watchlist_id': 999,
        'symbol': 'TCS',
        'position': 0,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('upgrading a v1 database creates the watchlist tables', () async {
    sqfliteFfiInit();
    final path =
        '${(await databaseFactoryFfi.getDatabasesPath())}/upgrade_test.db';
    await databaseFactoryFfi.deleteDatabase(path);
    final v1 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(version: 1, onCreate: (_, _) async {}),
    );
    await v1.close();

    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: DatabaseHelper.databaseVersion,
        onConfigure: DatabaseHelper.onConfigure,
        onCreate: DatabaseHelper.onCreate,
        onUpgrade: DatabaseHelper.onUpgrade,
      ),
    );
    final upgraded = WatchlistRepositoryImpl.withDatabase(v2);
    final w = await upgraded.createWatchlist('After upgrade');
    await upgraded.addStock(w.id, 'ITC', 0);
    expect((await upgraded.getWatchlists()).single.symbols, ['ITC']);
    await v2.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });
}
