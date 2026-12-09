import 'package:equatable/equatable.dart';

/// One price update emitted by the market data engine.
class PriceTick extends Equatable {
  const PriceTick({
    required this.symbol,
    required this.price,
    required this.change,
    required this.timestamp,
  });

  final String symbol;

  /// New price in paise.
  final int price;

  /// Difference from the previous price, in paise.
  final int change;

  final DateTime timestamp;

  @override
  List<Object?> get props => [symbol, price, change, timestamp];
}
