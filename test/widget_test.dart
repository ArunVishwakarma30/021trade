import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/main.dart';

import 'helpers/in_memory_portfolio.dart';
import 'helpers/in_memory_watchlist_repository.dart';

void main() {
  testWidgets('create watchlist, add stock with live price, remove it', (
    tester,
  ) async {
    final service = MarketDataService.test(
      random: Random(1),
      ticksPerSecond: 20,
    );

    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(),
        watchlistRepository: InMemoryWatchlistRepository(),
      ),
    );
    await tester.pump(); // finish loading
    expect(find.text('Watchlists'), findsOneWidget);
    expect(find.textContaining('No watchlists yet'), findsOneWidget);

    // Create.
    await tester.tap(find.text('New watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tech');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Tech'), findsOneWidget);
    expect(find.text('0 stocks'), findsOneWidget);

    // Duplicate name is rejected.
    await tester.tap(find.text('New watchlist'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'tech');
    await tester.tap(find.text('Create'));
    await tester.pump();
    expect(find.textContaining('already exists'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // Open detail and add a stock.
    await tester.tap(find.text('Tech'));
    await tester.pumpAndSettle();
    expect(find.textContaining('No stocks yet'), findsOneWidget);
    await tester.tap(find.text('Add stock').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('RELIANCE'));
    await tester.pumpAndSettle();
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.textContaining('₹'), findsOneWidget);

    // Price follows the service.
    await tester.pump(const Duration(seconds: 3));
    final price = service.stockFor('RELIANCE')!.price;
    expect(price, isNot(295000)); // feed moved it
    expect(find.text(PriceFormatter.price(price)), findsOneWidget);

    // Reorder: add a second stock, then move it to the top.
    await tester.tap(find.text('Add stock').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('TCS'));
    await tester.pumpAndSettle();
    // Drag TCS by its handle above RELIANCE.
    final handle = find.byIcon(Icons.drag_handle);
    final g = await tester.startGesture(tester.getCenter(handle.last));
    await tester.pump();
    await g.moveBy(const Offset(0, -60));
    await tester.pump();
    await g.moveBy(const Offset(0, -60));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('TCS')).dy,
      lessThan(tester.getTopLeft(find.text('RELIANCE')).dy),
    );
    await tester.drag(find.text('TCS'), const Offset(-600, 0));
    await tester.pumpAndSettle();

    // Swipe to remove.
    await tester.drag(find.text('RELIANCE'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    expect(find.text('Removed RELIANCE'), findsOneWidget);
    expect(find.textContaining('No stocks yet'), findsOneWidget);

    service.stop();
    await tester.pump(const Duration(seconds: 5)); // let the snackbar expire
  });

  testWidgets('shows previously saved watchlists on startup', (tester) async {
    final service = MarketDataService.test(random: Random(2));
    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        portfolio: InMemoryPortfolio(),
        watchlistRepository: InMemoryWatchlistRepository([
          Watchlist(id: 7, name: 'Saved', symbols: const ['ITC', 'LT']),
        ]),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pump();
    expect(find.text('Saved'), findsOneWidget);
    expect(find.text('2 stocks'), findsOneWidget);

    await tester.tap(find.text('Saved'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('ITC')).dy,
      lessThan(tester.getTopLeft(find.text('LT')).dy),
    );
    service.stop();
  });
}
