import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:test_app/core/database/database_helper.dart';
import 'package:test_app/features/trade/data/repositories/portfolio_repositories_impl.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/domain/entities/order.dart';
import 'package:test_app/features/trade/domain/entities/order_side.dart';
import 'package:test_app/features/trade/domain/usecases/place_order.dart';

import '../../helpers/test_database.dart';

void main() {
  late Database db;
  late PortfolioUnitOfWorkImpl portfolio;
  late PlaceOrder placeOrder;

  setUp(() async {
    db = await openTestDatabase();
    portfolio = PortfolioUnitOfWorkImpl.withDatabase(db);
    placeOrder = PlaceOrder(portfolio, clock: () => DateTime(2026));
  });
  tearDown(() => db.close());

  OrderRequest buy(String s, int q, int p) =>
      OrderRequest(side: OrderSide.buy, symbol: s, quantity: q, price: p);
  OrderRequest sell(String s, int q, int p) =>
      OrderRequest(side: OrderSide.sell, symbol: s, quantity: q, price: p);

  Future<int> balance() => portfolio.wallet.getBalance();
  Future<Holding?> holding(String s) => portfolio.holdings.getHolding(s);

  test('new database starts with the initial wallet and no holdings', () async {
    expect(await balance(), DatabaseHelper.initialWalletBalance);
    expect(await portfolio.holdings.getHoldings(), isEmpty);
  });

  test('buy deducts balance and creates a holding', () async {
    final r = await placeOrder(buy('TCS', 3, 410000));
    expect(await balance(), 10000000 - 1230000);
    expect(
      await holding('TCS'),
      const Holding(symbol: 'TCS', quantity: 3, avgCost: 410000),
    );
    expect(r.balanceAfter, 10000000 - 1230000);
    expect(r.holdingQuantityAfter, 3);
    expect(r.avgCostAfter, 410000);
    expect(r.executedAt, DateTime(2026));
  });

  test(
    'second buy recomputes weighted average cost (rounded half up)',
    () async {
      await placeOrder(buy('ITC', 2, 46500));
      await placeOrder(buy('ITC', 1, 46601));
      // (2*46500 + 46601) / 3 = 46533.67 -> 46534
      expect((await holding('ITC'))!.avgCost, 46534);
      expect((await holding('ITC'))!.quantity, 3);
      expect(await balance(), 10000000 - 93000 - 46601);
    },
  );

  test('buy can spend the whole balance exactly', () async {
    await placeOrder(buy('SBIN', 125, 80000));
    expect(await balance(), 0);
  });

  test(
    'buy with insufficient balance is rejected and changes nothing',
    () async {
      await expectLater(
        placeOrder(buy('TCS', 25, 410000)), // 1,02,50,000 > 1,00,00,000
        throwsA(
          isA<InsufficientFunds>()
              .having((e) => e.required, 'required', 10250000)
              .having((e) => e.available, 'available', 10000000),
        ),
      );
      expect(await balance(), 10000000);
      expect(await holding('TCS'), isNull);
    },
  );

  test('partial sell credits balance and keeps avg cost', () async {
    await placeOrder(buy('INFY', 10, 185000));
    final r = await placeOrder(sell('INFY', 4, 190000));
    expect(await balance(), 10000000 - 1850000 + 760000);
    expect(
      await holding('INFY'),
      const Holding(symbol: 'INFY', quantity: 6, avgCost: 185000),
    );
    expect(r.holdingQuantityAfter, 6);
  });

  test('selling everything removes the holding', () async {
    await placeOrder(buy('LT', 2, 365000));
    final r = await placeOrder(sell('LT', 2, 360000));
    expect(await holding('LT'), isNull);
    expect(await balance(), 10000000 - 730000 + 720000);
    expect(r.holdingQuantityAfter, 0);
    expect(r.avgCostAfter, isNull);
  });

  test('selling more than held, or nothing held, is rejected', () async {
    await expectLater(
      placeOrder(sell('TCS', 1, 410000)),
      throwsA(isA<InsufficientHoldings>().having((e) => e.held, 'held', 0)),
    );
    await placeOrder(buy('TCS', 2, 410000));
    final before = await balance();
    await expectLater(
      placeOrder(sell('TCS', 3, 410000)),
      throwsA(isA<InsufficientHoldings>().having((e) => e.held, 'held', 2)),
    );
    expect(await balance(), before);
    expect((await holding('TCS'))!.quantity, 2);
  });

  test('invalid quantity or price is rejected', () {
    expect(
      () => placeOrder(buy('TCS', 0, 410000)),
      throwsA(isA<InvalidOrder>()),
    );
    expect(() => placeOrder(buy('TCS', 1, 0)), throwsA(isA<InvalidOrder>()));
  });

  test('a failure mid-transaction rolls back every write', () async {
    await expectLater(
      portfolio.run((tx) async {
        await tx.wallet.setBalance(1);
        await tx.holdings.saveHolding(
          const Holding(symbol: 'TCS', quantity: 1, avgCost: 1),
        );
        await tx.orders.recordOrder(
          OrderReceipt(
            order: buy('TCS', 1, 1),
            balanceAfter: 1,
            holdingQuantityAfter: 1,
            avgCostAfter: 1,
            executedAt: DateTime(2026),
          ),
        );
        throw StateError('boom');
      }),
      throwsStateError,
    );
    expect(await balance(), 10000000);
    expect(await holding('TCS'), isNull);
    expect(await portfolio.orders.getOrders(), isEmpty);
  });

  test('every executed order is recorded; rejected ones are not', () async {
    var t = 0;
    final clocked = PlaceOrder(
      portfolio,
      clock: () => DateTime.utc(2026, 1, 1, 9, 15, t++),
    );
    await clocked(buy('TCS', 2, 410000));
    await expectLater(
      clocked(sell('ITC', 1, 46500)),
      throwsA(isA<OrderRejection>()),
    );
    await clocked(sell('TCS', 1, 412345));

    final orders = await portfolio.orders.getOrders();
    expect(orders.map((o) => (o.side, o.symbol, o.quantity, o.price)), [
      (OrderSide.sell, 'TCS', 1, 412345), // newest first
      (OrderSide.buy, 'TCS', 2, 410000),
    ]);
    expect(orders.first.value, 412345);
    expect(orders.first.balanceAfter, await balance());
    expect(orders.last.balanceAfter, 10000000 - 820000);
    expect(orders.first.executedAt.toUtc(), DateTime.utc(2026, 1, 1, 9, 15, 1));
  });

  test('validate mirrors the execution rules', () {
    OrderRejection? v(OrderRequest o, {int balance = 1000, int held = 0}) =>
        PlaceOrder.validate(o, balance: balance, heldQuantity: held);
    expect(v(buy('X', 1, 1000)), isNull); // exactly affordable
    expect(v(buy('X', 1, 1001)), isA<InsufficientFunds>());
    expect(v(buy('X', 0, 10)), isA<InvalidOrder>());
    expect(v(sell('X', 1, 10)), isA<InsufficientHoldings>());
    expect(v(sell('X', 3, 10), held: 3), isNull);
    expect(v(sell('X', 4, 10), held: 3), isA<InsufficientHoldings>());
    expect(
      v(buy('X', 3, 50000), balance: 100000)!.message,
      'Insufficient balance: order value ₹1,500.00, available ₹1,000.00',
    );
    expect(
      v(sell('X', 1, 10))!.message,
      "You don't hold any shares of this stock",
    );
  });

  test('concurrent orders cannot overspend', () async {
    // Each costs 60% of the balance; only one may succeed.
    final results = await Future.wait([
      placeOrder(
        buy('TCS', 15, 400000),
      ).then((_) => true, onError: (_) => false),
      placeOrder(
        buy('INFY', 15, 400000),
      ).then((_) => true, onError: (_) => false),
    ]);
    expect(results.where((ok) => ok).length, 1);
    expect(await balance(), 10000000 - 6000000);
  });

  test('schema rejects negative balance and non-positive quantity', () async {
    expect(
      () => db.update(DatabaseHelper.walletTable, {'balance': -1}),
      throwsA(isA<DatabaseException>()),
    );
    expect(
      () => db.insert(DatabaseHelper.holdingsTable, {
        'symbol': 'X',
        'quantity': 0,
        'avg_cost': 1,
      }),
      throwsA(isA<DatabaseException>()),
    );
  });

  test(
    'upgrading a v3 database adds the orders table and keeps data',
    () async {
      sqfliteFfiInit();
      final path =
          '${await databaseFactoryFfi.getDatabasesPath()}/v3_upgrade.db';
      await databaseFactoryFfi.deleteDatabase(path);
      final v3 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: 3,
          onCreate: (db, _) => DatabaseHelper.onUpgrade(db, 1, 3),
        ),
      );
      await v3.update(DatabaseHelper.walletTable, {'balance': 123});
      await v3.close();

      final v4 = await databaseFactoryFfi.openDatabase(
        path,
        options: OpenDatabaseOptions(
          version: DatabaseHelper.databaseVersion,
          onConfigure: DatabaseHelper.onConfigure,
          onCreate: DatabaseHelper.onCreate,
          onUpgrade: DatabaseHelper.onUpgrade,
        ),
      );
      final upgraded = PortfolioUnitOfWorkImpl.withDatabase(v4);
      expect(await upgraded.wallet.getBalance(), 123);
      expect(await upgraded.orders.getOrders(), isEmpty);
      await v4.close();
      await databaseFactoryFfi.deleteDatabase(path);
    },
  );

  test('upgrading a v2 database adds a seeded wallet and holdings', () async {
    sqfliteFfiInit();
    final path = '${await databaseFactoryFfi.getDatabasesPath()}/v2_upgrade.db';
    await databaseFactoryFfi.deleteDatabase(path);
    final v2 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: (db, _) => DatabaseHelper.onUpgrade(db, 1, 2),
      ),
    );
    await v2.insert(DatabaseHelper.watchlistsTable, {'name': 'Kept'});
    await v2.close();

    final v3 = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: DatabaseHelper.databaseVersion,
        onConfigure: DatabaseHelper.onConfigure,
        onCreate: DatabaseHelper.onCreate,
        onUpgrade: DatabaseHelper.onUpgrade,
      ),
    );
    final upgraded = PortfolioUnitOfWorkImpl.withDatabase(v3);
    expect(
      await upgraded.wallet.getBalance(),
      DatabaseHelper.initialWalletBalance,
    );
    await PlaceOrder(upgraded)(buy('ITC', 1, 46500));
    expect((await upgraded.holdings.getHoldings()).single.symbol, 'ITC');
    expect(
      (await v3.query(DatabaseHelper.watchlistsTable)).single['name'],
      'Kept',
    );
    await v3.close();
    await databaseFactoryFfi.deleteDatabase(path);
  });
}
