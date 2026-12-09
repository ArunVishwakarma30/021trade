import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:test_app/core/router/app_router.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/portfolio/presentation/pages/portfolio_page.dart';
import 'package:test_app/features/portfolio/presentation/widgets/holding_row.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/presentation/pages/order_confirmation_page.dart';
import 'package:test_app/features/trade/presentation/pages/trade_ticket_page.dart';
import 'package:test_app/features/watchlist/presentation/pages/watchlists_page.dart';
import 'package:test_app/main.dart';

import '../../helpers/in_memory_portfolio.dart';
import '../../helpers/in_memory_watchlist_repository.dart';

/// Prices tick constantly, so pump fixed frames instead of pumpAndSettle.
Future<void> _frames(WidgetTester tester, [int n = 30]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<MarketDataService> _openPortfolio(
  WidgetTester tester,
  InMemoryPortfolio portfolio,
) async {
  tester.view.physicalSize = const Size(420, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = MarketDataService.test(random: Random(3), ticksPerSecond: 10);
  await tester.pumpWidget(
    MyApp(
      marketDataService: service,
      portfolio: portfolio,
      watchlistRepository: InMemoryWatchlistRepository(),
    ),
  );
  await tester.pump();
  // No in-app entry point yet; navigate via the router.
  GoRouter.of(
    tester.element(find.byType(WatchlistsPage)),
  ).push(AppRoutes.portfolio);
  await _frames(tester);
  return service;
}

Future<void> _finish(WidgetTester tester, MarketDataService service) async {
  service.stop();
  await tester.pump(const Duration(seconds: 2));
}

List<String> _rowOrder(WidgetTester tester) => tester
    .widgetList<HoldingRow>(find.byType(HoldingRow))
    .map((r) => r.symbol)
    .toList();

void main() {
  testWidgets('empty state', (tester) async {
    final service = await _openPortfolio(tester, InMemoryPortfolio());
    expect(find.byType(PortfolioPage), findsOneWidget);
    expect(find.textContaining('No holdings yet'), findsOneWidget);
    await _finish(tester, service);
  });

  testWidgets('rows, live summary, sorting', (tester) async {
    final portfolio = InMemoryPortfolio(
      holdings: const [
        Holding(symbol: 'TCS', quantity: 2, avgCost: 400000),
        Holding(symbol: 'ITC', quantity: 10, avgCost: 50000),
      ],
    );
    final service = await _openPortfolio(tester, portfolio);

    expect(find.byType(HoldingRow), findsNWidgets(2));
    expect(
      find.text('Qty 2 · Avg ${PriceFormatter.price(400000)}'),
      findsOneWidget,
    );
    expect(
      find.text('Qty 10 · Avg ${PriceFormatter.price(50000)}'),
      findsOneWidget,
    );

    // Summary uses live prices.
    void expectSummary() {
      final tcs = service.stockFor('TCS')!.price;
      final itc = service.stockFor('ITC')!.price;
      final value = 2 * tcs + 10 * itc;
      expect(
        find.descendant(
          of: find.byKey(const Key('totalInvested')),
          matching: find.text(PriceFormatter.price(1300000)),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('totalValue')),
          matching: find.text(PriceFormatter.price(value)),
        ),
        findsOneWidget,
      );
      expect(find.text(PriceFormatter.price(2 * tcs)), findsOneWidget);
    }

    expectSummary();
    await _frames(tester, 120); // ~2s of ticks
    expectSummary();

    // Default sort is P&L: TCS (bought well below) above ITC (bought above).
    expect(_rowOrder(tester), ['TCS', 'ITC']);

    await tester.tap(find.byTooltip('Sort'));
    await _frames(tester);
    await tester.tap(find.text('Sort by Symbol'));
    await _frames(tester);
    expect(_rowOrder(tester), ['ITC', 'TCS']);

    await tester.tap(find.byTooltip('Sort'));
    await _frames(tester);
    await tester.tap(find.text('Sort by Value'));
    await _frames(tester);
    expect(_rowOrder(tester), ['TCS', 'ITC']); // ~8.2L vs ~4.65K

    await _finish(tester, service);
  });

  testWidgets('tap opens the ticket; returning shows the updated holding', (
    tester,
  ) async {
    final portfolio = InMemoryPortfolio(
      holdings: const [Holding(symbol: 'ITC', quantity: 10, avgCost: 46000)],
    );
    final service = await _openPortfolio(tester, portfolio);

    await tester.tap(find.text('ITC'));
    await _frames(tester);
    expect(find.byType(TradeTicketPage), findsOneWidget);

    // Sell 4, confirm, Done -> back on the portfolio with 6 left.
    await tester.tap(find.text('Sell'));
    await tester.enterText(find.byKey(const Key('quantityField')), '4');
    await tester.pump();
    await tester.tap(find.text('Sell ITC'));
    await _frames(tester);
    expect(find.byType(OrderConfirmationPage), findsOneWidget);
    await tester.tap(find.text('Done'));
    await _frames(tester);

    expect(find.byType(PortfolioPage), findsOneWidget);
    expect(
      find.text('Qty 6 · Avg ${PriceFormatter.price(46000)}'),
      findsOneWidget,
    );

    await _finish(tester, service);
  });
}
