import 'package:go_router/go_router.dart';

import '../../features/watchlist/presentation/pages/watchlist_detail_page.dart';
import '../../features/watchlist/presentation/pages/watchlists_page.dart';

class AppRoutes {
  AppRoutes._();

  static const String watchlists = '/';
  static String watchlistDetail(int id) => '/watchlists/$id';
}

GoRouter createAppRouter() => GoRouter(
  initialLocation: AppRoutes.watchlists,
  routes: [
    GoRoute(
      path: AppRoutes.watchlists,
      builder: (_, _) => const WatchlistsPage(),
      routes: [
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
