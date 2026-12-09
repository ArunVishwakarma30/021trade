import 'package:equatable/equatable.dart';

import '../../../../core/utils/price_formatter.dart';

import 'order_side.dart';

/// An order to execute at [price] (paise per share).
class OrderRequest extends Equatable {
  const OrderRequest({
    required this.side,
    required this.symbol,
    required this.quantity,
    required this.price,
  });

  final OrderSide side;
  final String symbol;
  final int quantity;
  final int price;

  /// quantity * price, in paise.
  int get value => quantity * price;

  @override
  List<Object?> get props => [side, symbol, quantity, price];
}

/// The result of an executed order.
class OrderReceipt extends Equatable {
  const OrderReceipt({
    required this.order,
    required this.balanceAfter,
    required this.holdingQuantityAfter,
    required this.avgCostAfter,
    required this.executedAt,
  });

  final OrderRequest order;

  /// Wallet balance after the order, in paise.
  final int balanceAfter;

  /// Shares held after the order (0 if the position was closed).
  final int holdingQuantityAfter;

  /// Average cost after the order (null if the position was closed).
  final int? avgCostAfter;

  final DateTime executedAt;

  @override
  List<Object?> get props => [
    order,
    balanceAfter,
    holdingQuantityAfter,
    avgCostAfter,
    executedAt,
  ];
}

/// An order refused by a business rule. [message] is shown to the user.
sealed class OrderRejection implements Exception {
  const OrderRejection();

  String get message;

  @override
  String toString() => 'OrderRejection: $message';
}

class InsufficientFunds extends OrderRejection {
  const InsufficientFunds({required this.required, required this.available});

  final int required;
  final int available;

  @override
  String get message =>
      'Insufficient balance: order value ${PriceFormatter.price(required)}, '
      'available ${PriceFormatter.price(available)}';
}

class InsufficientHoldings extends OrderRejection {
  const InsufficientHoldings({required this.requested, required this.held});

  final int requested;
  final int held;

  @override
  String get message => held == 0
      ? 'You don\'t hold any shares of this stock'
      : 'You only hold $held ${held == 1 ? 'share' : 'shares'}';
}

class InvalidOrder extends OrderRejection {
  const InvalidOrder(this.message);

  @override
  final String message;
}
