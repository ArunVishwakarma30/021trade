import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/injection_container.dart';
import 'core/router/app_router.dart';
import 'features/market_data/data/services/market_data_service.dart';
import 'features/market_data/presentation/cubit/market_cubit.dart';
import 'features/watchlist/domain/repositories/watchlist_repository.dart';
import 'features/watchlist/presentation/cubit/watchlists_cubit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();
  runApp(
    MyApp(
      marketDataService: sl<MarketDataService>(),
      watchlistRepository: sl<WatchlistRepository>(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    required this.marketDataService,
    required this.watchlistRepository,
  });

  final MarketDataService marketDataService;
  final WatchlistRepository watchlistRepository;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final GoRouter _router = createAppRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          lazy: false, // start the price feed at app launch
          create: (_) => MarketCubit(widget.marketDataService),
        ),
        BlocProvider(
          create: (_) => WatchlistsCubit(widget.watchlistRepository)..load(),
        ),
      ],
      child: MaterialApp.router(
        title: 'Watchlists',
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        ),
        routerConfig: _router,
      ),
    );
  }
}
