import 'holdings_repository.dart';
import 'wallet_repository.dart';

/// Gives access to the wallet and holdings, and runs multi-step updates
/// atomically.
abstract class PortfolioUnitOfWork {
  WalletRepository get wallet;
  HoldingsRepository get holdings;

  /// Runs [body] in one transaction. If it throws, nothing is saved.
  Future<T> run<T>(
    Future<T> Function(WalletRepository wallet, HoldingsRepository holdings)
    body,
  );
}
