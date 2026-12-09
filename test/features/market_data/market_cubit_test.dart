import 'dart:math';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/market_data/data/services/market_data_service.dart';
import 'package:test_app/features/market_data/presentation/cubit/market_cubit.dart';

void main() {
  test(
    'starts the feed, mirrors every tick, and leaves the feed running on close',
    () {
      fakeAsync((async) {
        final service = MarketDataService.test(
          random: Random(7),
          ticksPerSecond: 20,
        );
        final cubit = MarketCubit(service);
        expect(service.isRunning, isTrue);
        expect(cubit.state.stocks.keys, service.symbols);

        var emits = 0;
        cubit.stream.listen((_) => emits++);
        async.elapse(const Duration(seconds: 1));
        expect(emits, 20);
        for (final s in service.stocks) {
          expect(cubit.state[s.symbol], s);
        }

        cubit.setTickRate(50);
        expect(cubit.ticksPerSecond, 50);
        expect(service.ticksPerSecond, 50);

        cubit.close();
        async.flushMicrotasks();
        expect(service.isRunning, isTrue); // shared feed keeps going
        service.stop();
      });
    },
  );
}
