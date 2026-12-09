import 'package:go_router/go_router.dart';

import '../../features/market_data/presentation/pages/market_overview_page.dart';
import '../../features/watchlist/presentation/pages/watchlist_detail_page.dart';
import '../../features/watchlist/presentation/pages/watchlists_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String watchlists = '/';
  static String watchlistDetail(int id) => '/watchlists/$id';
  static const String marketOverview = '/market';
}

GoRouter createAppRouter() => GoRouter(
  initialLocation: AppRoutes.watchlists,
  routes: [
    GoRoute(
      path: AppRoutes.watchlists,
      builder: (_, _) => const WatchlistsPage(),
      routes: [
        GoRoute(path: 'market', builder: (_, _) => const MarketOverviewPage()),
        GoRoute(
          path: 'watchlists/:id',
          builder: (_, state) => WatchlistDetailPage(
            watchlistId: int.tryParse(state.pathParameters['id']!) ?? -1,
          ),
        ),
      ],
    ),
  ],
);
