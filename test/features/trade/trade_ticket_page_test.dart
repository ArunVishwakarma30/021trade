import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/core/utils/price_formatter.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/presentation/cubit/market_cubit.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/domain/repositories/portfolio_unit_of_work.dart';
import 'package:test_app/features/trade/presentation/pages/order_confirmation_page.dart';
import 'package:test_app/features/trade/presentation/pages/trade_ticket_page.dart';
import 'package:test_app/features/watchlist/domain/entities/watchlist.dart';
import 'package:test_app/main.dart';

import '../../helpers/in_memory_portfolio.dart';
import '../../helpers/in_memory_watchlist_repository.dart';

FilledButton _submitButton(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

final _qty = find.byKey(const Key('quantityField'));

/// Prices tick constantly, so pump fixed frames instead of pumpAndSettle.
Future<void> _frames(WidgetTester tester, [int n = 30]) async {
  for (var i = 0; i < n; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

/// Launches the app and opens the ticket for [symbol] from a watchlist row.
Future<MarketDataService> _openTicket(
  WidgetTester tester,
  InMemoryPortfolio portfolio, {
  String symbol = 'TCS',
  double ticksPerSecond = 10,
}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final service = MarketDataService.test(
    random: Random(5),
    ticksPerSecond: ticksPerSecond,
  );
  await tester.pumpWidget(
    MyApp(
      marketDataService: service,
      portfolio: portfolio,
      watchlistRepository: InMemoryWatchlistRepository([
        Watchlist(id: 1, name: 'W', symbols: [symbol]),
      ]),
    ),
  );
  await tester.pump();
  await tester.tap(find.text('W'));
  await _frames(tester);
  await tester.tap(find.text(symbol));
  await _frames(tester);
  return service;
}

Future<void> _finish(WidgetTester tester, MarketDataService service) async {
  service.stop();
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  testWidgets('form: live LTP, order value, validation, real wallet balance', (
    tester,
  ) async {
    final portfolio = InMemoryPortfolio(balance: 5000000);
    final service = await _openTicket(tester, portfolio);

    expect(find.byType(TradeTicketPage), findsOneWidget);
    expect(find.text('Buy TCS'), findsOneWidget);
    expect(find.text(PriceFormatter.price(5000000)), findsOneWidget);

    // Empty quantity -> disabled.
    expect(_submitButton(tester).onPressed, isNull);
    expect(find.text('—'), findsOneWidget); // order value placeholder

    // Non-digits are filtered out; zero is invalid.
    await tester.enterText(_qty, 'abc');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNull);
    await tester.enterText(_qty, '0');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNull);
    expect(find.text('Enter a quantity greater than 0'), findsOneWidget);
    await tester.enterText(_qty, '-5');
    await tester.pump();
    expect(find.text('5'), findsOneWidget); // '-' stripped

    // Valid quantity -> enabled, value = qty * LTP.
    await tester.enterText(_qty, '12');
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

    // Sell side label.
    await tester.tap(find.text('Sell'));
    await tester.pump();
    expect(find.text('Sell TCS'), findsOneWidget);

    await _finish(tester, service);
  });

  testWidgets('buy executes, persists, and shows the confirmation', (
    tester,
  ) async {
    final portfolio = InMemoryPortfolio();
    final service = await _openTicket(tester, portfolio, ticksPerSecond: 1);

    await tester.enterText(_qty, '2');
    await tester.pump();
    final price = service.stockFor('TCS')!.price;
    await tester.tap(find.text('Buy TCS'));
    await _frames(tester);

    // Wallet and holdings updated with integer paise.
    final h = await portfolio.getHolding('TCS');
    expect(h!.quantity, 2);
    expect(portfolio.balance, 10000000 - 2 * h.avgCost);
    expect(h.avgCost, price);

    // Confirmation replaced the ticket.
    expect(find.byType(OrderConfirmationPage), findsOneWidget);
    expect(find.byType(TradeTicketPage), findsNothing);
    expect(find.text('Buy order executed'), findsOneWidget);
    expect(find.text(PriceFormatter.price(2 * price)), findsOneWidget);
    expect(find.text(PriceFormatter.price(portfolio.balance)), findsOneWidget);

    // Done returns to the watchlist.
    await tester.tap(find.text('Done'));
    await _frames(tester);
    expect(find.byType(OrderConfirmationPage), findsNothing);
    expect(find.text('W'), findsOneWidget); // watchlist title

    await _finish(tester, service);
  });

  testWidgets(
    'order value above balance: inline error as you type, submit blocked',
    (tester) async {
      final portfolio = InMemoryPortfolio(balance: 100000); // ₹1,000
      final service = await _openTicket(tester, portfolio);

      // One TCS share (~₹4,100) already exceeds ₹1,000: no tap needed.
      await tester.enterText(_qty, '1');
      await tester.pump();
      expect(find.textContaining('Insufficient balance'), findsOneWidget);
      expect(find.textContaining('available ₹1,000.00'), findsOneWidget);
      expect(_submitButton(tester).onPressed, isNull);

      // Tapping the disabled button does nothing.
      await tester.tap(find.text('Buy TCS'));
      await _frames(tester, 5);
      expect(find.byType(TradeTicketPage), findsOneWidget);
      expect(portfolio.balance, 100000);
      expect(await portfolio.getHolding('TCS'), isNull);
      expect(await portfolio.getOrders(), isEmpty);

      // The check follows live LTP: still blocked after prices move.
      await _frames(tester, 60);
      expect(_submitButton(tester).onPressed, isNull);

      // Clearing the quantity clears the error.
      await tester.enterText(_qty, '');
      await tester.pump();
      expect(find.textContaining('Insufficient balance'), findsNothing);

      await _finish(tester, service);
    },
  );

  testWidgets('selling more than held is blocked inline; selling all works', (
    tester,
  ) async {
    final portfolio = InMemoryPortfolio(
      holdings: const [Holding(symbol: 'TCS', quantity: 3, avgCost: 400000)],
    );
    final service = await _openTicket(tester, portfolio);

    await tester.tap(find.text('Sell'));
    await tester.enterText(_qty, '5');
    await tester.pump();
    expect(find.text('You only hold 3 shares'), findsOneWidget);
    expect(_submitButton(tester).onPressed, isNull);
    expect((await portfolio.getHolding('TCS'))!.quantity, 3);

    // Switching to Buy removes the holdings error.
    await tester.tap(find.text('Buy'));
    await tester.pump();
    expect(find.text('You only hold 3 shares'), findsNothing);
    await tester.tap(find.text('Sell'));
    await tester.pump();

    // Selling all of it works, removes the holding and records the order.
    await tester.enterText(_qty, '3');
    await tester.pump();
    expect(_submitButton(tester).onPressed, isNotNull);
    final price = service.stockFor('TCS')!.price;
    await tester.tap(find.text('Sell TCS'));
    await _frames(tester);
    expect(await portfolio.getHolding('TCS'), isNull);
    expect(portfolio.balance, 10000000 + 3 * price);
    expect(find.text('Sell order executed'), findsOneWidget);
    expect(find.text('None'), findsOneWidget); // holding after
    final orders = await portfolio.getOrders();
    expect(orders.single.quantity, 3);
    expect(orders.single.price, price);

    await _finish(tester, service);
  });

  testWidgets('sell with no holding is blocked inline', (tester) async {
    final service = await _openTicket(tester, InMemoryPortfolio());
    await tester.tap(find.text('Sell'));
    await tester.enterText(_qty, '1');
    await tester.pump();
    expect(
      find.text("You don't hold any shares of this stock"),
      findsOneWidget,
    );
    expect(_submitButton(tester).onPressed, isNull);
    await _finish(tester, service);
  });

  testWidgets('unknown symbol shows a message', (tester) async {
    final service = MarketDataService.test();
    await tester.pumpWidget(
      RepositoryProvider<PortfolioUnitOfWork>.value(
        value: InMemoryPortfolio(),
        child: BlocProvider(
          create: (_) => MarketCubit(service),
          child: const MaterialApp(home: TradeTicketPage(symbol: 'NOPE')),
        ),
      ),
    );
    expect(find.text('Unknown symbol "NOPE"'), findsOneWidget);
    service.stop();
  });
}
