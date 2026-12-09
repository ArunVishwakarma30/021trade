import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_app/features/watchlist/data/repositories/watchlist_repository_impl.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/features/watchlist/presentation/cubit/watchlists_cubit.dart';

import '../../helpers/in_memory_watchlist_repository.dart';
import '../../helpers/test_database.dart';

void main() {
  group('with SQLite repository', () {
    late Database db;
    late WatchlistsCubit cubit;

    setUp(() async {
      db = await openTestDatabase();
      cubit = WatchlistsCubit(WatchlistRepositoryImpl.withDatabase(db));
    });
    tearDown(() async {
      await cubit.close();
      await db.close();
    });

    /// Simulates an app restart: a new cubit loading from the same database.
    Future<List<Watchlist>> reloaded() async {
      final fresh = WatchlistsCubit(WatchlistRepositoryImpl.withDatabase(db));
      await fresh.load();
      final result = fresh.state.watchlists;
      await fresh.close();
      return result;
    }

    test('starts loading, then shows saved data', () async {
      expect(cubit.state.isLoading, isTrue);
      await cubit.load();
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.watchlists, isEmpty);
    });

    test('every edit survives a restart', () async {
      await cubit.load();
      final a = (await cubit.create('  Tech  '))!;
      final b = (await cubit.create('Banks'))!;
      expect(await cubit.create('  '), isNull);

      await cubit.rename(a, 'IT');
      for (final s in ['TCS', 'INFY', 'SBIN', 'TCS']) {
        await cubit.addSymbol(a, s);
      }
      await cubit.removeSymbol(a, 'INFY');
      await cubit.addSymbol(a, 'INFY', index: 1); // undo
      await cubit.moveSymbol(a, 0, 2);
      await cubit.addSymbol(b, 'ITC');
      await cubit.delete(b);

      final expected = [
        Watchlist(id: a, name: 'IT', symbols: const ['INFY', 'SBIN', 'TCS']),
      ];
      expect(cubit.state.watchlists, expected);
      expect(await reloaded(), expected);
    });

    test('state updates immediately and writes run in call order', () async {
      await cubit.load();
      final id = (await cubit.create('W'))!;
      // Fire without awaiting, as the UI does.
      cubit.addSymbol(id, 'TCS');
      cubit.addSymbol(id, 'INFY');
      cubit.moveSymbol(id, 1, 0);
      final last = cubit.removeSymbol(id, 'TCS');
      expect(cubit.state.byId(id)!.symbols, ['INFY']);
      await last;
      expect((await reloaded()).single.symbols, ['INFY']);
    });

    test('isNameTaken is case-insensitive and can exclude a list', () async {
      await cubit.load();
      final a = (await cubit.create('Tech'))!;
      expect(cubit.isNameTaken(' tech '), isTrue);
      expect(cubit.isNameTaken('tech', exceptId: a), isFalse);
    });
  });

  test('a failed write reloads state from the repository', () async {
    final repo = _FailingRepository([
      Watchlist(id: 1, name: 'W', symbols: const ['TCS']),
    ]);
    final cubit = WatchlistsCubit(repo);
    await cubit.load();

    await cubit.removeSymbol(1, 'TCS');
    expect(cubit.state.byId(1)!.symbols, ['TCS']);
    await cubit.close();
  });
}

class _FailingRepository extends InMemoryWatchlistRepository {
  _FailingRepository(super.initial);

  @override
  Future<void> removeStock(int watchlistId, String symbol) =>
      Future.error(StateError('disk full'));
}
