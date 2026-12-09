import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/portfolio/presentation/widgets/holding_row.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/features/watchlist/presentation/widgets/stock_row.dart';
import 'package:test_app/main.dart';

import 'helpers/in_memory_portfolio.dart';
import 'helpers/in_memory_watchlist_repository.dart';

/// Scenarios from the assignment's "Expected scenarios" lists that aren't
/// already covered by feature tests.

Future<void> _frames(WidgetTester tester, [int n = 30]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Text of the price shown in the [StockRow] for [symbol].
String _rowPrice(WidgetTester tester, String symbol) {
  final texts = tester
      .widgetList<Text>(
        find.descendant(
          of: find.widgetWithText(StockRow, symbol),
          matching: find.byType(Text),
        ),
      )
      .map((t) => t.data ?? '')
      .where((s) => s.startsWith('₹'));
  return texts.single;
}

void main() {
  late MarketDataService service;

  Future<void> launch(
    WidgetTester tester, {
    List<Watchlist> watchlists = const [],
    List<Holding> holdings = const [],
  }) async {
    tester.view.physicalSize = const Size(420, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    service = MarketDataService.test(random: Random(21), ticksPerSecond: 50);
    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(holdings: holdings),
        watchlistRepository: InMemoryWatchlistRepository(watchlists),
      ),
    );
    await tester.pump();
  }

  Future<void> finish(WidgetTester tester) async {
    service.stop();
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('after reordering, every row still shows its own live price', (
    tester,
  ) async {
    await launch(
      tester,
      watchlists: [
        Watchlist(id: 1, name: 'W', symbols: const ['TCS', 'ITC', 'SBIN']),
      ],
    );
    await tester.tap(find.text('W'));
    await _frames(tester);

    // Drag SBIN (last) to the top by its handle.
    final handle = find.descendant(
      of: find.widgetWithText(StockRow, 'SBIN'),
      matching: find.byIcon(Icons.drag_handle),
    );
    final g = await tester.startGesture(tester.getCenter(handle));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await g.moveBy(const Offset(0, -40));
      await tester.pump();
    }
    await g.up();
    await _frames(tester);
    expect(
      tester.getTopLeft(find.text('SBIN')).dy,
      lessThan(tester.getTopLeft(find.text('TCS')).dy),
    );

    // Ticks keep flowing; each row must track its own symbol.
    for (var round = 0; round < 3; round++) {
      await _frames(tester, 20);
      for (final s in ['TCS', 'ITC', 'SBIN']) {
        expect(
          _rowPrice(tester, s),
          PriceFormatter.price(service.stockFor(s)!.price),
          reason: '$s row shows a stale or foreign price',
        );
      }
    }
    await finish(tester);
  });

  testWidgets('the same stock in two watchlists shows identical live prices', (
    tester,
  ) async {
    await launch(
      tester,
      watchlists: [
        Watchlist(id: 1, name: 'A', symbols: const ['INFY']),
        Watchlist(id: 2, name: 'B', symbols: const ['INFY', 'LT']),
      ],
    );
    // Both lists must match the single feed at every moment we look.
    for (final list in ['A', 'B']) {
      await tester.tap(find.text(list));
      await _frames(tester); // let the push transition finish
      for (var round = 0; round < 3; round++) {
        await _frames(tester, 10);
        expect(
          _rowPrice(tester, 'INFY'),
          PriceFormatter.price(service.stockFor('INFY')!.price),
          reason: 'INFY in $list differs from the feed',
        );
      }
      await tester.pageBack();
      await _frames(tester);
    }
    await finish(tester);
  });

  testWidgets('returning to Market overview shows current, not stale, prices', (
    tester,
  ) async {
    await launch(tester);
    await tester.tap(find.byTooltip('Market overview'));
    await _frames(tester);
    await tester.pageBack();
    await _frames(tester);

    // Prices move while the screen is closed.
    final before = {for (final s in service.stocks) s.symbol: s.price};
    await _frames(tester, 120);
    expect(service.stocks.any((s) => s.price != before[s.symbol]), isTrue);

    await tester.tap(find.byTooltip('Market overview'));
    // Build the pushed page without advancing time (no ticks in between).
    await tester.pump();
    await tester.pump();
    for (final s in service.stocks) {
      expect(
        find.text(PriceFormatter.price(s.price)),
        findsOneWidget,
        reason: '${s.symbol} not current on return',
      );
    }
    await finish(tester);
  });

  testWidgets('holdings summary equals the sum of the rows at every tick', (
    tester,
  ) async {
    await launch(
      tester,
      holdings: const [
        Holding(symbol: 'RELIANCE', quantity: 7, avgCost: 290012),
        Holding(symbol: 'ITC', quantity: 133, avgCost: 46601),
        Holding(symbol: 'AXISBANK', quantity: 9, avgCost: 116789),
      ],
    );
    await tester.tap(find.byTooltip('Holdings'));
    await _frames(tester);
    expect(find.byType(HoldingRow), findsNWidgets(3));

    for (var round = 0; round < 10; round++) {
      await _frames(tester, 3);
      // Row values as displayed (first ₹ amount in each row's value column).
      var sum = 0;
      for (final s in ['RELIANCE', 'ITC', 'AXISBANK']) {
        final qty = {'RELIANCE': 7, 'ITC': 133, 'AXISBANK': 9}[s]!;
        final ltp = service.stockFor(s)!.price;
        expect(
          find.descendant(
            of: find.widgetWithText(HoldingRow, s),
            matching: find.text(PriceFormatter.price(qty * ltp)),
          ),
          findsOneWidget,
        );
        sum += qty * ltp;
      }
      expect(
        find.descendant(
          of: find.byKey(const Key('totalValue')),
          matching: find.text(PriceFormatter.price(sum)),
        ),
        findsOneWidget,
        reason: 'summary != sum of rows at round $round',
      );
    }
    await finish(tester);
  });
}
