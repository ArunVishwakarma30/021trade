import 'package:equatable/equatable.dart';

/// A position in one stock. [avgCost] is per share, in paise.
class Holding extends Equatable {
  const Holding({
    required this.symbol,
    required this.quantity,
    required this.avgCost,
  });

  final String symbol;
  final int quantity;
  final int avgCost;

  @override
  List<Object?> get props => [symbol, quantity, avgCost];
}
