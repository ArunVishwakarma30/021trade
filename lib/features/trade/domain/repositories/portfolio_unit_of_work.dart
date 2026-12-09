import 'holdings_repository.dart';
import 'order_history_repository.dart';
import 'wallet_repository.dart';

/// The repositories available inside one [PortfolioUnitOfWork.run]
/// transaction. Everything done through them commits or rolls back together.
class PortfolioTransaction {
  const PortfolioTransaction({
    required this.wallet,
    required this.holdings,
    required this.orders,
  });

  final WalletRepository wallet;
  final HoldingsRepository holdings;
  final OrderHistoryRepository orders;
}

/// Gives access to the wallet, holdings and order history, and runs
/// multi-step updates atomically.
abstract class PortfolioUnitOfWork {
  WalletRepository get wallet;
  HoldingsRepository get holdings;
  OrderHistoryRepository get orders;

  /// Runs [body] in one transaction. If it throws, nothing is saved.
  Future<T> run<T>(Future<T> Function(PortfolioTransaction tx) body);
}
