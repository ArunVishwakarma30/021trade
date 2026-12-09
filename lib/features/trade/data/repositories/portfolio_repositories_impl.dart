import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../core/database/database_helper.dart';
import '../../domain/entities/holding.dart';
import '../../domain/repositories/holdings_repository.dart';
import '../../domain/repositories/portfolio_unit_of_work.dart';
import '../../domain/repositories/wallet_repository.dart';

typedef _Executor = Future<DatabaseExecutor> Function();

const _wallet = DatabaseHelper.walletTable;
const _holdings = DatabaseHelper.holdingsTable;

/// Reads and writes the single wallet row.
class WalletRepositoryImpl implements WalletRepository {
  WalletRepositoryImpl(this._executor);

  final _Executor _executor;

  @override
  Future<int> getBalance() async {
    final db = await _executor();
    final rows = await db.query(
      _wallet,
      columns: ['balance'],
      where: 'id = ?',
      whereArgs: [DatabaseHelper.walletId],
    );
    if (rows.isEmpty) throw StateError('Wallet row is missing');
    return rows.first['balance']! as int;
  }

  @override
  Future<void> setBalance(int balance) async {
    if (balance < 0) {
      throw ArgumentError.value(balance, 'balance', 'must not be negative');
    }
    final db = await _executor();
    final updated = await db.update(
      _wallet,
      {'balance': balance},
      where: 'id = ?',
      whereArgs: [DatabaseHelper.walletId],
    );
    if (updated != 1) throw StateError('Wallet row is missing');
  }
}

class HoldingsRepositoryImpl implements HoldingsRepository {
  HoldingsRepositoryImpl(this._executor);

  final _Executor _executor;

  static Holding _fromRow(Map<String, Object?> r) => Holding(
    symbol: r['symbol']! as String,
    quantity: r['quantity']! as int,
    avgCost: r['avg_cost']! as int,
  );

  @override
  Future<List<Holding>> getHoldings() async {
    final db = await _executor();
    return (await db.query(
      _holdings,
      orderBy: 'symbol',
    )).map(_fromRow).toList();
  }

  @override
  Future<Holding?> getHolding(String symbol) async {
    final db = await _executor();
    final rows = await db.query(
      _holdings,
      where: 'symbol = ?',
      whereArgs: [symbol],
    );
    return rows.isEmpty ? null : _fromRow(rows.first);
  }

  @override
  Future<void> saveHolding(Holding holding) async {
    if (holding.quantity <= 0) {
      throw ArgumentError.value(holding.quantity, 'quantity', 'must be > 0');
    }
    final db = await _executor();
    await db.insert(_holdings, {
      'symbol': holding.symbol,
      'quantity': holding.quantity,
      'avg_cost': holding.avgCost,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> deleteHolding(String symbol) async {
    final db = await _executor();
    await db.delete(_holdings, where: 'symbol = ?', whereArgs: [symbol]);
  }
}

/// SQLite-backed [PortfolioUnitOfWork].
class PortfolioUnitOfWorkImpl implements PortfolioUnitOfWork {
  PortfolioUnitOfWorkImpl(DatabaseHelper helper)
    : _db = (() => helper.database);

  @visibleForTesting
  PortfolioUnitOfWorkImpl.withDatabase(Database database)
    : _db = (() async => database);

  final Future<Database> Function() _db;

  @override
  WalletRepository get wallet => WalletRepositoryImpl(_db);

  @override
  HoldingsRepository get holdings => HoldingsRepositoryImpl(_db);

  @override
  Future<T> run<T>(
    Future<T> Function(WalletRepository wallet, HoldingsRepository holdings)
    body,
  ) async {
    final db = await _db();
    return db.transaction((txn) {
      Future<DatabaseExecutor> executor() async => txn;
      return body(
        WalletRepositoryImpl(executor),
        HoldingsRepositoryImpl(executor),
      );
    });
  }
}
