import 'package:equatable/equatable.dart';

import '../../domain/entities/order.dart';

class TradeState extends Equatable {
  const TradeState({
    this.isLoading = true,
    this.balance,
    this.heldQuantity = 0,
    this.isSubmitting = false,
    this.error,
    this.receipt,
  });

  final bool isLoading;

  /// Wallet balance in paise; null until loaded or if loading failed.
  final int? balance;

  /// Shares of this ticket's symbol currently held.
  final int heldQuantity;

  final bool isSubmitting;

  /// Why the last order was rejected or failed; shown inline.
  final String? error;

  /// Set once when an order executes.
  final OrderReceipt? receipt;

  TradeState copyWith({
    bool? isLoading,
    int? balance,
    int? heldQuantity,
    bool? isSubmitting,
    String? error,
    bool clearError = false,
    OrderReceipt? receipt,
  }) => TradeState(
    isLoading: isLoading ?? this.isLoading,
    balance: balance ?? this.balance,
    heldQuantity: heldQuantity ?? this.heldQuantity,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    error: clearError ? null : (error ?? this.error),
    receipt: receipt ?? this.receipt,
  );

  @override
  List<Object?> get props => [
    isLoading,
    balance,
    heldQuantity,
    isSubmitting,
    error,
    receipt,
  ];
}
