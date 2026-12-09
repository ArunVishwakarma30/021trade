import 'package:test_app/core/database/database_helper.dart';
import 'package:test_app/features/trade/domain/entities/holding.dart';
import 'package:test_app/features/trade/domain/entities/order.dart';
import 'package:test_app/features/trade/domain/entities/order_record.dart';
import 'package:test_app/features/trade/domain/repositories/holdings_repository.dart';
import 'package:test_app/features/trade/domain/repositories/order_history_repository.dart';
import 'package:test_app/features/trade/domain/repositories/portfolio_unit_of_work.dart';
import 'package:test_app/features/trade/domain/repositories/wallet_repository.dart';

/// Fake portfolio for widget tests (sqflite I/O can't run in fakeAsync).
/// [run] snapshots state and restores it if the body throws.
class InMemoryPortfolio
    implements
        PortfolioUnitOfWork,
        WalletRepository,
        HoldingsRepository,
        OrderHistoryRepository {
  InMemoryPortfolio({
    this.balance = DatabaseHelper.initialWalletBalance,
    List<Holding> holdings = const [],
  }) : _holdings = {for (final h in holdings) h.symbol: h};

  int balance;
  final Map<String, Holding> _holdings;
  final List<OrderRecord> _orders = [];

  @override
  WalletRepository get wallet => this;
  @override
  HoldingsRepository get holdings => this;
  @override
  OrderHistoryRepository get orders => this;

  /// Transaction view; override in tests to inject failures.
  PortfolioTransaction get transaction =>
      PortfolioTransaction(wallet: this, holdings: this, orders: this);

  @override
  Future<T> run<T>(Future<T> Function(PortfolioTransaction tx) body) async {
    final savedBalance = balance;
    final savedHoldings = Map.of(_holdings);
    final savedOrders = List.of(_orders);
    try {
      return await body(transaction);
    } catch (_) {
      balance = savedBalance;
      _holdings
        ..clear()
        ..addAll(savedHoldings);
      _orders
        ..clear()
        ..addAll(savedOrders);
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

  @override
  Future<int> recordOrder(OrderReceipt r) async {
    final id = _orders.length + 1;
    _orders.add(
      OrderRecord(
        id: id,
        side: r.order.side,
        symbol: r.order.symbol,
        quantity: r.order.quantity,
        price: r.order.price,
        balanceAfter: r.balanceAfter,
        executedAt: r.executedAt,
      ),
    );
    return id;
  }

  @override
  Future<List<OrderRecord>> getOrders() async => _orders.reversed.toList();
}
