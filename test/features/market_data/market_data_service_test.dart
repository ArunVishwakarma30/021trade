import 'dart:math';
import 'package:fake_async/fake_async.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/market_data/data/datasources/initial_stocks.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/domain/entities/price_tick.dart';
import 'package:test_app/features/market_data/domain/entities/stock.dart';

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

  test('start is idempotent and stop halts ticks', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(4),
        ticksPerSecond: 10,
      );
      var count = 0;
      service.ticks.listen((_) => count++);
      service
        ..start()
        ..start(); // must not double the rate
      async.elapse(const Duration(seconds: 1));
      expect(count, 10);
      service.stop();
      expect(service.isRunning, isFalse);
      async.elapse(const Duration(seconds: 1));
      expect(count, 10);
    });
  });

  test('dispose closes the stream and the service cannot restart', () {
    fakeAsync((async) {
      final service = MarketDataService.test();
      var done = false;
      service.ticks.listen(null, onDone: () => done = true);
      service.start();
      service.dispose();
      async.flushMicrotasks();
      expect(done, isTrue);
      service.start();
      expect(service.isRunning, isFalse);
    });
  });

  test('a late subscriber sees the same shared state', () {
    fakeAsync((async) {
      final service = MarketDataService.test(
        random: Random(5),
        ticksPerSecond: 10,
      );
      service.start();
      async.elapse(const Duration(seconds: 1));
      final late = <PriceTick>[];
      service.ticks.listen(late.add);
      async.elapse(const Duration(milliseconds: 500));
      service.stop();
      expect(late, isNotEmpty);
      // Snapshot agrees with the last tick each symbol received.
      final last = <String, int>{for (final t in late) t.symbol: t.price};
      last.forEach((s, p) => expect(service.stockFor(s)!.price, p));
    });
  });

  test('price never drops below 1 paise', () {
    fakeAsync((async) {
      // 100% max move per tick forces prices toward the floor.
      final service = MarketDataService.test(
        random: Random(6),
        ticksPerSecond: 100,
        maxDeltaBasisPoints: 10000,
      );
      var minSeen = 1 << 62;
      service.ticks.listen((t) {
        if (t.price < minSeen) minSeen = t.price;
      });
      service.start();
      async.elapse(const Duration(seconds: 30));
      service.stop();
      expect(minSeen, greaterThanOrEqualTo(1));
      for (final s in service.stocks) {
        expect(s.price, greaterThanOrEqualTo(1));
        expect(s.price - s.openPrice, s.dayChange);
      }
    });
  });

  test('Stock day change and percent', () {
    const s = Stock(symbol: 'X', price: 10500, openPrice: 10000, change: -20);
    expect(s.dayChange, 500);
    expect(s.dayChangePercent, 5);
    expect(s.copyWith(price: 9000).dayChange, -1000);
    expect(
      const Stock(symbol: 'Z', price: 1, openPrice: 0).dayChangePercent,
      0,
    );
  });
}
