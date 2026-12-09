import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:integration_test/integration_test.dart';
import 'package:test_app/core/router/app_router.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/features/watchlist/presentation/pages/watchlists_page.dart';
import 'package:test_app/main.dart';

import '../test/helpers/in_memory_portfolio.dart';
import '../test/helpers/in_memory_watchlist_repository.dart';

/// Frame-timing check of the live screens under a fast feed.
///
/// Run in profile mode on a real device or desktop:
///   flutter drive --profile -d macos \
///     --driver=test_driver/perf_driver.dart \
///     --target=integration_test/perf_test.dart
/// Results: build/integration_response_data.json
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  const measureFor = Duration(seconds: 5);

  Future<MarketDataService> launch(WidgetTester tester, double tps) async {
    final service = MarketDataService.test(ticksPerSecond: tps);
    final symbols = service.symbols;
    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(
          holdings: [
            for (final s in symbols)
              Holding(
                symbol: s,
                quantity: 5,
                avgCost: service.stockFor(s)!.price,
              ),
          ],
        ),
        watchlistRepository: InMemoryWatchlistRepository([
          Watchlist(id: 1, name: 'All', symbols: symbols),
        ]),
      ),
    );
    await tester.pumpAndSettle();
    return service;
  }

  Future<void> run(
    WidgetTester tester, {
    required String key,
    required double tps,
    required Future<void> Function() open,
  }) async {
    final service = await launch(tester, tps);
    await open();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    await binding.watchPerformance(
      () => Future<void>.delayed(measureFor),
      reportKey: key,
    );
    service.stop();
    await tester.pump(const Duration(milliseconds: 600));
  }

  for (final tps in [50.0, 200.0]) {
    final t = tps.toInt();

    testWidgets('market overview @ $t tps', (tester) async {
      await run(
        tester,
        key: 'market_overview_${t}tps',
        tps: tps,
        open: () async => tester.tap(find.byTooltip('Market overview')),
      );
    });

    testWidgets('watchlist detail (10 stocks) @ $t tps', (tester) async {
      await run(
        tester,
        key: 'watchlist_detail_${t}tps',
        tps: tps,
        open: () async => tester.tap(find.text('All')),
      );
    });

    testWidgets('portfolio (10 holdings) @ $t tps', (tester) async {
      await run(
        tester,
        key: 'portfolio_${t}tps',
        tps: tps,
        open: () async => GoRouter.of(
          tester.element(find.byType(WatchlistsPage)),
        ).push(AppRoutes.portfolio),
      );
    });
  }
}
