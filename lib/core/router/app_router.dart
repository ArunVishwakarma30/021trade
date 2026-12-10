import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../../features/market_data/presentation/pages/market_overview_page.dart';
import '../../features/portfolio/presentation/pages/portfolio_page.dart';
import '../../features/trade/domain/entities/order.dart';
import '../../features/trade/presentation/pages/order_confirmation_page.dart';
import '../../features/trade/presentation/pages/trade_ticket_page.dart';
import '../../features/watchlist/presentation/pages/watchlist_detail_page.dart';
import '../../features/watchlist/presentation/pages/watchlists_page.dart';

/// Every location the app can navigate to. Use these instead of string
/// literals so paths stay in one place.
class AppRoutes {
  AppRoutes._();

  static const String watchlists = '/';
  static String watchlistDetail(int id) => '/watchlists/$id';
  static const String marketOverview = '/market';
  static String trade(String symbol) => '/trade/$symbol';
  static const String orderConfirmation = '/order-confirmation';
  static const String portfolio = '/portfolio';
}

/// App-wide [RouteObserver]. Pages that mix in [RouteAware] subscribe to it,
/// e.g. to refresh when a page pushed on top of them is popped.
typedef AppRouteObserver = RouteObserver<ModalRoute<void>>;

/// Builds the app router. [observers] are attached to the root navigator
/// (route-aware refreshes and navigation logging).
GoRouter createAppRouter({
  List<NavigatorObserver> observers = const [],
}) => GoRouter(
  initialLocation: AppRoutes.watchlists,
  observers: observers,
  routes: [
    GoRoute(
      path: AppRoutes.watchlists,
      builder: (_, _) => const WatchlistsPage(),
      // All screens are children of '/', so a deep link or a reload always
      // has the watchlists page underneath and Back leads home.
      routes: [
        GoRoute(
          path: 'order-confirmation',
          // `extra` is lost on a browser reload, so the page handles null.
          builder: (_, state) =>
              OrderConfirmationPage(receipt: state.extra as OrderReceipt?),
        ),
        GoRoute(
          path: 'trade/:symbol',
          builder: (_, state) =>
              TradeTicketPage(symbol: state.pathParameters['symbol']!),
        ),
        GoRoute(path: 'market', builder: (_, _) => const MarketOverviewPage()),
        GoRoute(path: 'portfolio', builder: (_, _) => const PortfolioPage()),
        GoRoute(
          path: 'watchlists/:id',
          builder: (_, state) => WatchlistDetailPage(
            // A malformed id maps to -1, which renders "Watchlist not found".
            watchlistId: int.tryParse(state.pathParameters['id']!) ?? -1,
          ),
        ),
      ],
    ),
  ],
);
