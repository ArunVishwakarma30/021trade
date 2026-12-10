import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'core/router/navigation_logger.dart';
import 'core/theme/app_theme.dart';
import 'features/market_data/data/services/market_data_service.dart';
import 'features/market_data/presentation/cubit/market_cubit.dart';
import 'features/trade/domain/repositories/portfolio_unit_of_work.dart';
import 'features/watchlist/domain/repositories/watchlist_repository.dart';
import 'features/watchlist/presentation/cubit/watchlists_cubit.dart';

Future<void> main() async {
  // Needed before any plugin call (sqflite/path_provider) made by DI setup.
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(
    MyApp(
      marketDataService: sl<MarketDataService>(),
      watchlistRepository: sl<WatchlistRepository>(),
      portfolio: sl<PortfolioUnitOfWork>(),
    ),
  );
}

/// Root widget. Dependencies come in through the constructor (not read from
/// get_it here) so tests can pass fakes such as `MarketDataService.test()`.
class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.marketDataService,
    required this.watchlistRepository,
    required this.portfolio,
  });

  final MarketDataService marketDataService;
  final WatchlistRepository watchlistRepository;
  final PortfolioUnitOfWork portfolio;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  // Created once per app (not in build) so navigation state survives rebuilds.
  // The route observer lets pages react to being revealed again (RouteAware);
  // NavigationLogger logs every push/pop in debug builds.
  final AppRouteObserver _routeObserver = AppRouteObserver();
  late final GoRouter _router = createAppRouter(
    observers: [_routeObserver, NavigationLogger()],
  );

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AppRouteObserver>.value(value: _routeObserver),
        RepositoryProvider<PortfolioUnitOfWork>.value(value: widget.portfolio),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            lazy: false, // start the price feed at app launch
            create: (_) => MarketCubit(widget.marketDataService),
          ),
          // Loads saved watchlists from SQLite immediately; the home page
          // shows a spinner until it finishes.
          BlocProvider(
            create: (_) => WatchlistsCubit(widget.watchlistRepository)..load(),
          ),
        ],
        child: MaterialApp.router(
          title: '021 Trade',
          debugShowCheckedModeBanner: false,
          // The app ships a dark design only, regardless of the OS setting.
          theme: AppTheme.dark(),
          darkTheme: AppTheme.dark(),
          themeMode: ThemeMode.dark,
          routerConfig: _router,
        ),
      ),
    );
  }
}
