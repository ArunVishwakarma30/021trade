import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/domain/entities/price_tick.dart';
import 'package:test_app/features/market_data/presentation/widgets/market_overview_row.dart';
import 'package:test_app/main.dart';

import '../../helpers/in_memory_portfolio.dart';
import '../../helpers/in_memory_watchlist_repository.dart';

Color _flashColorOf(WidgetTester tester, String symbol) {
  final row = find.byKey(ValueKey(symbol));
  return tester
      .widget<ColoredBox>(
        find.descendant(of: row, matching: find.byType(ColoredBox)).first,
      )
      .color;
}

void main() {
  testWidgets('lists all stocks, flashes on tick, tick rate is configurable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final service = MarketDataService.test(
      random: Random(4),
      ticksPerSecond: 1,
    );
    final ticks = <PriceTick>[];
    service.ticks.listen(ticks.add);

    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(),
        watchlistRepository: InMemoryWatchlistRepository(),
      ),
    );
    await tester.pump();
    await tester.tap(find.byTooltip('Market overview'));
    await tester.pumpAndSettle();

    expect(find.text('Market'), findsOneWidget);
    expect(find.byType(MarketOverviewRow), findsNWidgets(10));
    for (final s in service.symbols) {
      expect(find.text(s), findsOneWidget);
    }
    expect(find.text('1/s'), findsOneWidget);

    // One tick -> that row flashes in the right colour, others don't.
    ticks.clear();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 16));
    final tick = ticks.single;
    final flash = _flashColorOf(tester, tick.symbol);
    expect(flash.a, greaterThan(0));
    if (tick.change > 0) {
      expect(flash.g, greaterThan(flash.r));
    } else {
      expect(flash.r, greaterThan(flash.g));
    }
    final other = service.symbols.firstWhere((s) => s != tick.symbol);
    expect(_flashColorOf(tester, other).a, 0);
    expect(
      find.descendant(
        of: find.byKey(ValueKey(tick.symbol)),
        matching: find.text(PriceFormatter.price(tick.price)),
      ),
      findsOneWidget,
    );

    // Flash fades out.
    await tester.pump(MarketOverviewRow.flashDuration);
    expect(_flashColorOf(tester, tick.symbol).a, 0);

    // Raise the tick rate.
    await tester.tap(find.byTooltip('Tick rate'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('50 ticks/sec'));
    // Rows now flash constantly, so pumpAndSettle would never settle.
    await tester.pump(const Duration(milliseconds: 400));
    expect(service.ticksPerSecond, 50);
    expect(find.text('50/s'), findsOneWidget);

    ticks.clear();
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 1000 ~/ 60));
    }
    expect(ticks.length, inInclusiveRange(48, 52));
    // UI shows the latest price for every stock.
    for (final s in service.stocks) {
      expect(
        find.descendant(
          of: find.byKey(ValueKey(s.symbol)),
          matching: find.text(PriceFormatter.price(s.price)),
        ),
        findsOneWidget,
      );
    }

    service.stop();
    await tester.pump(const Duration(seconds: 1));
  });
}
