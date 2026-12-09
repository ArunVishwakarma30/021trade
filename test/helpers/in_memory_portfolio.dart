import 'package:test_app/core/database/database_helper.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/domain/repositories/holdings_repository.dart';
import 'package:test_app/features/trade/domain/repositories/portfolio_unit_of_work.dart';
import 'package:test_app/features/trade/domain/repositories/wallet_repository.dart';

/// Fake portfolio for widget tests (sqflite I/O can't run in fakeAsync).
/// [run] snapshots state and restores it if the body throws.
class InMemoryPortfolio
    implements PortfolioUnitOfWork, WalletRepository, HoldingsRepository {
  InMemoryPortfolio({
    this.balance = DatabaseHelper.initialWalletBalance,
    List<Holding> holdings = const [],
  }) : _holdings = {for (final h in holdings) h.symbol: h};

  int balance;
  final Map<String, Holding> _holdings;

  @override
  WalletRepository get wallet => this;
  @override
  HoldingsRepository get holdings => this;

  @override
  Future<T> run<T>(
    Future<T> Function(WalletRepository, HoldingsRepository) body,
  ) async {
    final savedBalance = balance;
    final savedHoldings = Map.of(_holdings);
    try {
      return await body(this, this);
    } catch (_) {
      balance = savedBalance;
      _holdings
        ..clear()
        ..addAll(savedHoldings);
      rethrow;
    }
  }

  @override
  Future<int> getBalance() async => balance;
  @override
  Future<void> setBalance(int value) async => balance = value;
  @override
  Future<List<Holding>> getHoldings() async =>
      (_holdings.values.toList()..sort((a, b) => a.symbol.compareTo(b.symbol)));
  @override
  Future<Holding?> getHolding(String symbol) async => _holdings[symbol];
  @override
  Future<void> saveHolding(Holding h) async => _holdings[h.symbol] = h;
  @override
  Future<void> deleteHolding(String symbol) async => _holdings.remove(symbol);
}
