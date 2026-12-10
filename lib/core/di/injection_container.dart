import 'package:get_it/get_it.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/market_data/data/services/market_data_service.dart';
import '../../features/trade/data/repositories/portfolio_repositories_impl.dart';
import '../../features/trade/domain/repositories/portfolio_unit_of_work.dart';
import '../../features/watchlist/data/repositories/watchlist_repository_impl.dart';
import '../../features/watchlist/domain/repositories/watchlist_repository.dart';
import '../database/database_helper.dart';

/// Service locator used at the composition root (`main.dart`) only; widgets
/// receive their dependencies through constructors and providers.
final GetIt sl = GetIt.instance;

/// Registers app-wide singletons. Awaits the database so that it is open
/// before the first screen tries to read from it.
Future<void> initDependencies() async {
  sl.registerSingleton<DatabaseHelper>(DatabaseHelper.instance);
  // Opening SQLite is async; `allReady()` below waits for it.
  sl.registerSingletonAsync<Database>(() => sl<DatabaseHelper>().database);
  sl.registerSingleton<MarketDataService>(MarketDataService.instance);
  sl.registerLazySingleton<WatchlistRepository>(
    () => WatchlistRepositoryImpl(sl<DatabaseHelper>()),
  );
  sl.registerLazySingleton<PortfolioUnitOfWork>(
    () => PortfolioUnitOfWorkImpl(sl<DatabaseHelper>()),
  );
  await sl.allReady();
}
