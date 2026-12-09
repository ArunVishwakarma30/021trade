import 'dart:math';
// fake_async ships with flutter_test; not added to pubspec to keep this change scoped.
// ignore: depend_on_referenced_packages
import 'package:fake_async/fake_async.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/market_data/data/datasources/initial_stocks.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/domain/entities/price_tick.dart';

void main() {
  test('singleton returns the same instance', () {
    expect(identical(MarketDataService(), MarketDataService.instance), isTrue);
  });

  test('starts with the 10 hardcoded stocks', () {
    final service = MarketDataService.test();
    expect(service.symbols, kInitialStockPrices.keys.toList());
    for (final s in service.stocks) {
      expect(s.price, kInitialStockPrices[s.symbol]);
      expect(s.change, 0);
    }
  });

  test('emits ticks at the configured rate to all listeners', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(1),
        ticksPerSecond: 10,
      );
      final a = <PriceTick>[];
      final b = <PriceTick>[];
      service.ticks.listen(a.add);
      service.ticks.listen(b.add);

      service.start();
      async.elapse(const Duration(seconds: 1));
      service.stop();

      expect(a.length, 10);
      expect(a, b);
      for (final t in a) {
        expect(t.change, isNot(0));
        expect(service.stocks.any((s) => s.symbol == t.symbol), isTrue);
      }
      final last = a.last;
      expect(service.stockFor(last.symbol)!.price, last.price);
    });
  });

  test('deltas are small and stay consistent with snapshot', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(2),
        ticksPerSecond: 100,
      );
      final prices = Map.of(kInitialStockPrices);
      service.ticks.listen((t) {
        final prev = prices[t.symbol]!;
        expect(t.price - prev, t.change);
        expect(t.change.abs(), lessThanOrEqualTo(max(1, prev * 10 ~/ 10000)));
        prices[t.symbol] = t.price;
      });
      service.start();
      async.elapse(const Duration(seconds: 5));
      service.stop();
      for (final s in service.stocks) {
        expect(s.price, prices[s.symbol]);
      }
    });
  });

  test('changing tick rate while running takes effect', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(3),
        ticksPerSecond: 1,
      );
      var count = 0;
      service.ticks.listen((_) => count++);
      service.start();
      async.elapse(const Duration(seconds: 2));
      expect(count, 2);
      service.ticksPerSecond = 4;
      async.elapse(const Duration(seconds: 1));
      expect(count, 6);
      service.stop();
    });
  });

  test('rejects non-positive tick rate', () {
    expect(
      () => MarketDataService.test(ticksPerSecond: 0),
      throwsArgumentError,
    );
  });
}
