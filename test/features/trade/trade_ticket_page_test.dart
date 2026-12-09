import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/presentation/cubit/market_cubit.dart';
import 'package:test_app/features/trade/presentation/pages/trade_ticket_page.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/main.dart';

import '../../helpers/in_memory_watchlist_repository.dart';

FilledButton _submitButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  testWidgets('opens from a watchlist row; live LTP, order value, validation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final service = MarketDataService.test(
      random: Random(5),
      ticksPerSecond: 10,
    );
    await tester.pumpWidget(
      MyApp(
        marketDataService: service,
        watchlistRepository: InMemoryWatchlistRepository([
          Watchlist(id: 1, name: 'W', symbols: const ['TCS']),
        ]),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('W'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('TCS'));
    // Prices tick constantly, so pump fixed frames instead of pumpAndSettle.
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    // Ticket for TCS.
    expect(find.byType(TradeTicketPage), findsOneWidget);
    expect(find.text('Buy TCS'), findsOneWidget);
    expect(
      find.text(PriceFormatter.price(kPlaceholderWalletBalancePaise)),
      findsOneWidget,
    );

    // Empty quantity -> disabled.
    expect(_submitButton(tester).onPressed, isNull);
    expect(find.text('—'), findsOneWidget); // order value placeholder

    // Non-digits are filtered out; zero is invalid.
    await tester.enterText(find.byKey(const Key('quantityField')), 'abc');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNull);
    await tester.enterText(find.byKey(const Key('quantityField')), '0');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNull);
    expect(find.text('Enter a quantity greater than 0'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('quantityField')), '-5');
    await tester.pump();
    expect(find.text('5'), findsOneWidget); // '-' stripped

    // Valid quantity -> enabled, value = qty * LTP.
    await tester.enterText(find.byKey(const Key('quantityField')), '12');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNotNull);
    var price = service.stockFor('TCS')!.price;
    expect(find.text(PriceFormatter.price(price)), findsOneWidget);
    expect(find.text(PriceFormatter.price(price * 12)), findsOneWidget);

    // Live: wait until TCS moves, then LTP and value follow.
    final before = price;
    for (var i = 0; i < 100 && service.stockFor('TCS')!.price == before; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump();
    price = service.stockFor('TCS')!.price;
    expect(price, isNot(before));
    expect(find.text(PriceFormatter.price(price)), findsOneWidget);
    expect(find.text(PriceFormatter.price(price * 12)), findsOneWidget);

    // Sell side.
    await tester.tap(find.text('Sell'));
    await tester.pump();
    expect(find.text('Sell TCS'), findsOneWidget);

    // Submit only logs; page stays.
    await tester.tap(find.text('Sell TCS'));
    await tester.pump();
    expect(find.byType(TradeTicketPage), findsOneWidget);

    service.stop();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('unknown symbol shows a message', (tester) async {
    final service = MarketDataService.test();
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => MarketCubit(service),
        child: const MaterialApp(home: TradeTicketPage(symbol: 'NOPE')),
      ),
    );
    expect(find.text('Unknown symbol "NOPE"'), findsOneWidget);
    service.stop();
  });
}
