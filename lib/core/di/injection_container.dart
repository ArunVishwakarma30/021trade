import 'package:get_it/get_it.dart';
import 'package:sqflite/sqflite.dart';

import '../../features/market_data/data/services/market_data_service.dart';
import '../../features/trade/data/repositories/portfolio_repositories_impl.dart';
import '../../features/trade/domain/repositories/portfolio_unit_of_work.dart';
import '../../features/watchlist/data/repositories/watchlist_repository_impl.dart';
import '../../features/watchlist/domain/repositories/watchlist_repository.dart';
import '../database/database_helper.dart';

final GetIt sl = GetIt.instance;

Future<void> initDependencies() async {
  sl.registerSingleton<DatabaseHelper>(DatabaseHelper.instance);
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
