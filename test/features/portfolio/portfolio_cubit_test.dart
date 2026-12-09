import 'dart:math';

// fake_async ships with flutter_test; not added to pubspec to keep this change scoped.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/presentation/cubit/market_cubit.dart';
import 'package:test_app/features/portfolio/domain/entities/portfolio_position.dart';
import 'package:test_app/features/portfolio/presentation/cubit/portfolio_cubit.dart';
import 'package:test_app/features/portfolio/presentation/cubit/portfolio_state.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';

import '../../helpers/in_memory_portfolio.dart';

void main() {
  test('position and summary maths in integer paise', () {
    const a = PortfolioPosition(
      holding: Holding(symbol: 'TCS', quantity: 3, avgCost: 400000),
      ltp: 410050,
    );
    expect(a.invested, 1200000);
    expect(a.currentValue, 1230150);
    expect(a.pnl, 30150);
    expect(a.pnlPercent, closeTo(2.5125, 1e-9));

    const b = PortfolioPosition(
      holding: Holding(symbol: 'ITC', quantity: 10, avgCost: 50000),
      ltp: 46500,
    );
    final s = PortfolioSummary.of([a, b]);
    expect(s.invested, 1200000 + 500000);
    expect(s.currentValue, 1230150 + 465000);
    expect(s.pnl, 30150 - 35000);

    const noQuote = PortfolioPosition(
      holding: Holding(symbol: 'X', quantity: 2, avgCost: 100),
      ltp: null,
    );
    expect(noQuote.pnl, 0);
    expect(PortfolioSummary.of(const []).pnlPercent, 0);
  });

  test('loads, values live, sorts, and resorts at most once per interval', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(9),
        ticksPerSecond: 50,
      );
      final market = MarketCubit(service);
      final initial = {for (final s in service.stocks) s.symbol: s.price};
      final portfolio = InMemoryPortfolio(
        holdings: [
          // Big winner, big loser, and a flat one, at current prices.
          Holding(
            symbol: 'TCS',
            quantity: 10,
            avgCost: initial['TCS']! - 10000,
          ),
          Holding(
            symbol: 'ITC',
            quantity: 100,
            avgCost: initial['ITC']! + 5000,
          ),
          Holding(symbol: 'SBIN', quantity: 1, avgCost: initial['SBIN']!),
        ],
      );
      final cubit = PortfolioCubit(holdings: portfolio, market: market);

      cubit.load();
      async.flushMicrotasks();
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.sort, PortfolioSort.pnl);
      expect(cubit.state.order, ['TCS', 'SBIN', 'ITC']);

      cubit.setSort(PortfolioSort.symbol);
      expect(cubit.state.order, ['ITC', 'SBIN', 'TCS']);
      cubit.setSort(PortfolioSort.value);
      final byValue = [...cubit.state.positions]
        ..sort((a, b) => b.currentValue.compareTo(a.currentValue));
      expect(cubit.state.order, byValue.map((p) => p.symbol).toList());

      // Live: prices for held symbols follow the feed.
      final orderChanges = <List<String>>[];
      cubit.stream
          .map((s) => s.order)
          .distinct(listEquals)
          .listen(orderChanges.add);
      async.elapse(const Duration(seconds: 3));
      for (final s in ['TCS', 'ITC', 'SBIN']) {
        expect(cubit.state.prices[s], service.stockFor(s)!.price);
      }
      // Never more than one resort per second.
      expect(orderChanges.length, lessThanOrEqualTo(3));

      // Order matches current values after the throttle window.
      service.stop();
      async.elapse(const Duration(seconds: 2));
      final expected = [...cubit.state.positions]
        ..sort((a, b) {
          final c = b.currentValue.compareTo(a.currentValue);
          return c != 0 ? c : a.symbol.compareTo(b.symbol);
        });
      expect(cubit.state.order, expected.map((p) => p.symbol).toList());

      cubit.close();
      market.close();
      async.flushMicrotasks();
    });
  });

  test('ticks for symbols not held do not emit', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(1),
        ticksPerSecond: 20,
      );
      final market = MarketCubit(service);
      final cubit = PortfolioCubit(
        holdings: InMemoryPortfolio(),
        market: market,
      );
      cubit.load();
      async.flushMicrotasks();

      var emits = 0;
      cubit.stream.listen((_) => emits++);
      async.elapse(const Duration(seconds: 2));
      expect(emits, 0);

      service.stop();
      cubit.close();
      market.close();
      async.flushMicrotasks();
    });
  });
}
