import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/app_logger.dart';
import '../../domain/entities/order.dart';
import '../../domain/repositories/portfolio_unit_of_work.dart';
import '../../domain/usecases/place_order.dart';
import 'trade_state.dart';

/// State for one trade ticket: wallet balance, held quantity, order submit.
class TradeCubit extends Cubit<TradeState> {
  TradeCubit({
    required PortfolioUnitOfWork portfolio,
    required this.symbol,
    PlaceOrder? placeOrder,
  }) : _portfolio = portfolio,
       _placeOrder = placeOrder ?? PlaceOrder(portfolio),
       super(const TradeState());

  final String symbol;
  final PortfolioUnitOfWork _portfolio;
  final PlaceOrder _placeOrder;

  Future<void> load() async {
    try {
      final balance = await _portfolio.wallet.getBalance();
      final holding = await _portfolio.holdings.getHolding(symbol);
      if (isClosed) return;
      emit(
        state.copyWith(
          isLoading: false,
          balance: balance,
          heldQuantity: holding?.quantity ?? 0,
        ),
      );
    } catch (e, s) {
      appLogger.e('Failed to load wallet/holdings', error: e, stackTrace: s);
      if (!isClosed) emit(state.copyWith(isLoading: false));
    }
  }

  void clearError() {
    if (state.error != null) emit(state.copyWith(clearError: true));
  }

  /// Executes [order]. On success, emits a state with [TradeState.receipt];
  /// on failure, emits [TradeState.error].
  Future<void> submit(OrderRequest order) async {
    if (state.isSubmitting || state.receipt != null) return;
    emit(state.copyWith(isSubmitting: true, clearError: true));
    try {
      final receipt = await _placeOrder(order);
      appLogger.i(
        'Order executed: ${order.side.name.toUpperCase()} '
        '${order.quantity} ${order.symbol} @ ${order.price} paise '
        '(value ${order.value}, balance after ${receipt.balanceAfter})',
      );
      if (isClosed) return;
      emit(
        state.copyWith(
          isSubmitting: false,
          balance: receipt.balanceAfter,
          heldQuantity: receipt.holdingQuantityAfter,
          receipt: receipt,
        ),
      );
    } on OrderRejection catch (e) {
      appLogger.w('Order rejected: ${e.message}');
      if (!isClosed) {
        emit(state.copyWith(isSubmitting: false, error: e.message));
      }
    } catch (e, s) {
      appLogger.e('Order failed', error: e, stackTrace: s);
      if (!isClosed) {
        emit(
          state.copyWith(
            isSubmitting: false,
            error: 'Could not place the order. Please try again.',
          ),
        );
      }
    }
  }
}
