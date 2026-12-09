import 'package:equatable/equatable.dart';

import 'order_side.dart';

/// An executed order as stored in the order history. Amounts in paise.
class OrderRecord extends Equatable {
  const OrderRecord({
    required this.id,
    required this.side,
    required this.symbol,
    required this.quantity,
    required this.price,
    required this.balanceAfter,
    required this.executedAt,
  });

  final int id;
  final OrderSide side;
  final String symbol;
  final int quantity;

  /// Execution price per share (the LTP at submit).
  final int price;

  /// Wallet balance right after this order.
  final int balanceAfter;

  final DateTime executedAt;

  int get value => quantity * price;

  @override
  List<Object?> get props => [
    id,
    side,
    symbol,
    quantity,
    price,
    balanceAfter,
    executedAt,
  ];
}
