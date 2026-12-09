import 'package:flutter_test/flutter_test.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/domain/entities/order.dart';
import 'package:test_app/features/trade/domain/entities/order_side.dart';
import 'package:test_app/features/trade/domain/repositories/holdings_repository.dart';
import 'package:test_app/features/trade/domain/repositories/wallet_repository.dart';
import 'package:test_app/features/trade/presentation/cubit/trade_cubit.dart';

import '../../helpers/in_memory_portfolio.dart';

OrderRequest _buy(int qty, int price) => OrderRequest(
  side: OrderSide.buy,
  symbol: 'TCS',
  quantity: qty,
  price: price,
);

void main() {
  test('load reads balance and held quantity for its symbol', () async {
    final cubit = TradeCubit(
      portfolio: InMemoryPortfolio(
        balance: 500,
        holdings: const [
          Holding(symbol: 'TCS', quantity: 4, avgCost: 10),
          Holding(symbol: 'ITC', quantity: 9, avgCost: 10),
        ],
      ),
      symbol: 'TCS',
    );
    expect(cubit.state.isLoading, isTrue);
    await cubit.load();
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.balance, 500);
    expect(cubit.state.heldQuantity, 4);
    await cubit.close();
  });

  test('successful submit emits a receipt and updated balance', () async {
    final portfolio = InMemoryPortfolio(balance: 10000);
    final cubit = TradeCubit(portfolio: portfolio, symbol: 'TCS');
    await cubit.load();

    final states = [];
    final sub = cubit.stream.listen(states.add);
    await cubit.submit(_buy(3, 1000));
    await sub.cancel();

    expect(states.first.isSubmitting, isTrue);
    final last = cubit.state;
    expect(last.isSubmitting, isFalse);
    expect(last.receipt!.balanceAfter, 7000);
    expect(last.balance, 7000);
    expect(last.heldQuantity, 3);
    expect(last.error, isNull);
    expect(portfolio.balance, 7000);
    await cubit.close();
  });

  test('rejection shows its message; clearError removes it', () async {
    final cubit = TradeCubit(
      portfolio: InMemoryPortfolio(balance: 100),
      symbol: 'TCS',
    );
    await cubit.load();
    await cubit.submit(_buy(1, 1000));
    expect(cubit.state.error, 'Insufficient balance');
    expect(cubit.state.receipt, isNull);
    expect(cubit.state.isSubmitting, isFalse);
    cubit.clearError();
    expect(cubit.state.error, isNull);
    await cubit.close();
  });

  test(
    'unexpected failure shows a generic message and saves nothing',
    () async {
      final portfolio = _ExplodingPortfolio();
      final cubit = TradeCubit(portfolio: portfolio, symbol: 'TCS');
      await cubit.load();
      await cubit.submit(_buy(1, 100));
      expect(cubit.state.error, 'Could not place the order. Please try again.');
      expect(portfolio.balance, 10000000);
      await cubit.close();
    },
  );

  test(
    'ignores a second submit while one is in flight or after success',
    () async {
      final portfolio = InMemoryPortfolio(balance: 10000);
      final cubit = TradeCubit(portfolio: portfolio, symbol: 'TCS');
      await cubit.load();
      final first = cubit.submit(_buy(1, 1000));
      final second = cubit.submit(_buy(1, 1000)); // double tap
      await Future.wait([first, second]);
      await cubit.submit(_buy(1, 1000)); // after receipt
      expect(portfolio.balance, 9000);
      expect((await portfolio.getHolding('TCS'))!.quantity, 1);
      await cubit.close();
    },
  );
}

/// Fails after writing the balance, to prove the rollback path.
class _ExplodingPortfolio extends InMemoryPortfolio {
  @override
  Future<T> run<T>(
    Future<T> Function(WalletRepository, HoldingsRepository) body,
  ) => super.run((w, h) async {
    await body(w, _ExplodingHoldings());
    throw StateError('unreachable');
  });
}

class _ExplodingHoldings extends InMemoryPortfolio {
  @override
  Future<void> saveHolding(Holding h) async => throw StateError('disk full');
}
