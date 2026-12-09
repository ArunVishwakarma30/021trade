abstract class WalletRepository {
  /// Current balance in paise.
  Future<int> getBalance();

  /// Sets the balance in paise. Must not be negative.
  Future<void> setBalance(int balance);
}
