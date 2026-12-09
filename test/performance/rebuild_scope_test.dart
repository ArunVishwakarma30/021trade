import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_app/core/router/app_router.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/domain/entities/price_tick.dart';
import 'package:test_app/features/market_data/presentation/widgets/market_overview_row.dart';
import 'package:test_app/features/portfolio/presentation/cubit/portfolio_cubit.dart';
import 'package:test_app/features/portfolio/presentation/widgets/holding_row.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/features/watchlist/presentation/pages/watchlists_page.dart';
import 'package:test_app/features/watchlist/presentation/widgets/stock_row.dart';
import 'package:test_app/main.dart';

import '../helpers/in_memory_portfolio.dart';
import '../helpers/in_memory_watchlist_repository.dart';

/// Verifies that at 50 ticks/sec each tick rebuilds only the affected row,
/// not whole lists. Uses Flutter's debug rebuild hook to count rebuilds.
void main() {
  const tps = 50.0;

  late MarketDataService service;
  late List<PriceTick> ticks;
  final rowRebuilds = <String, int>{};
  var listRebuilds = 0;

  // Counting starts after the screen has settled, so every rebuild seen is
  // tick-driven. (The hook's builtOnce flag is only maintained when
  // debugPrintRebuildDirtyWidgets is on, so it can't be used here.)
  void record(Element element, bool _) {
    final w = element.widget;
    String? symbol;
    if (w is MarketOverviewRow) symbol = w.symbol;
    if (w is StockRow) symbol = w.symbol;
    if (w is HoldingRow) symbol = w.symbol;
    // The hook also fires for every descendant updated during a rebuild, so
    // count only rebuild roots: the row itself, or the BlocSelector inside it.
    if (symbol == null && w is BlocSelector) {
      symbol =
          element.findAncestorWidgetOfExactType<StockRow>()?.symbol ??
          element.findAncestorWidgetOfExactType<HoldingRow>()?.symbol;
    }
    if (symbol != null) {
      rowRebuilds[symbol] = (rowRebuilds[symbol] ?? 0) + 1;
    } else if (w is ListView || w is ReorderableListView) {
      listRebuilds++;
    } else if (w is BlocBuilder<PortfolioCubit, dynamic>) {
      listRebuilds++;
    }
  }

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    service = MarketDataService.test(random: Random(11), ticksPerSecond: tps);
    final symbols = service.symbols;
    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(
          holdings: [
            for (final s in symbols)
              Holding(
                symbol: s,
                quantity: 3,
                avgCost: service.stockFor(s)!.price,
              ),
          ],
        ),
        watchlistRepository: InMemoryWatchlistRepository([
          Watchlist(id: 1, name: 'All', symbols: symbols),
        ]),
      ),
    );
    await tester.pump();
  }

  /// Runs one second of live ticks and checks rebuild scope.
  Future<void> measure(WidgetTester tester, {int maxListRebuilds = 0}) async {
    // Settle the screen first so navigation builds aren't counted.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    ticks = [];
    final sub = service.ticks.listen(ticks.add);
    rowRebuilds.clear();
    listRebuilds = 0;
    debugOnRebuildDirtyWidget = record;
    for (var i = 0; i < 63; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    debugOnRebuildDirtyWidget = null;
    // Don't await: awaiting cancel() here leaves the fake-async zone and the
    // next tester.pump() never returns.
    unawaited(sub.cancel());
    // Stop before asserting: if an expect fails with the periodic feed still
    // running, the test binding spins forever flushing its timer.
    service.stop();

    expect(ticks.length, inInclusiveRange(45, 55));
    final ticked = {for (final t in ticks) t.symbol};
    final perSymbol = <String, int>{};
    for (final t in ticks) {
      perSymbol[t.symbol] = (perSymbol[t.symbol] ?? 0) + 1;
    }
    for (final s in service.symbols) {
      final rebuilds = rowRebuilds[s] ?? 0;
      if (ticked.contains(s)) {
        expect(rebuilds, greaterThan(0), reason: '$s ticked but never rebuilt');
      } else {
        expect(rebuilds, 0, reason: '$s rebuilt without a tick');
      }
      // At most a couple of element rebuilds per tick for that row.
      expect(
        rebuilds,
        lessThanOrEqualTo(2 * (perSymbol[s] ?? 0)),
        reason: '$s rebuilt too often',
      );
    }
    expect(
      listRebuilds,
      lessThanOrEqualTo(maxListRebuilds),
      reason: 'list container rebuilt on ticks',
    );
  }

  tearDown(() => debugOnRebuildDirtyWidget = null);

  testWidgets('market overview: one row per tick', (tester) async {
    await start(tester);
    await tester.tap(find.byTooltip('Market overview'));
    await measure(tester);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('watchlist detail: one row per tick', (tester) async {
    await start(tester);
    await tester.tap(find.text('All'));
    await measure(tester);
  });

  testWidgets('portfolio: one row per tick; list only on resort', (
    tester,
  ) async {
    await start(tester);
    GoRouter.of(
      tester.element(find.byType(WatchlistsPage)),
    ).push(AppRoutes.portfolio);
    // Sorted by P&L, so up to ~1 resort per second may rebuild the list.
    await measure(tester, maxListRebuilds: 4);
    await tester.pump(const Duration(seconds: 2));
  });
}
