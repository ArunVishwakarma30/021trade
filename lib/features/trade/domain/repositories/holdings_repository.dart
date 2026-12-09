import '../entities/holding.dart';

abstract class HoldingsRepository {
  /// All holdings ordered by symbol.
  Future<List<Holding>> getHoldings();

  Future<Holding?> getHolding(String symbol);

  /// Inserts or replaces the holding for its symbol. Quantity must be > 0.
  Future<void> saveHolding(Holding holding);

  Future<void> deleteHolding(String symbol);
}
