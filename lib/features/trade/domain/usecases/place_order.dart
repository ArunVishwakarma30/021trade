import '../entities/holding.dart';
import '../entities/order.dart';
import '../entities/order_side.dart';
import '../repositories/portfolio_unit_of_work.dart';

/// Executes a buy or sell against the wallet and holdings, atomically.
///
/// All amounts are integer paise. Throws an [OrderRejection] if a rule fails;
/// in that case nothing is changed.
class PlaceOrder {
  PlaceOrder(this._portfolio, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final PortfolioUnitOfWork _portfolio;
  final DateTime Function() _clock;

  /// Checks [order] against a balance and held quantity, without changing
  /// anything. Returns the rejection, or null if the order may proceed.
  ///
  /// Used by the ticket to block Submit as the user types, and again inside
  /// the transaction with the stored values, so both apply the same rules.
  static OrderRejection? validate(
    OrderRequest order, {
    required int balance,
    required int heldQuantity,
  }) {
    final invalid = _checkInput(order);
    if (invalid != null) return invalid;
    return switch (order.side) {
      OrderSide.buy when balance < order.value => InsufficientFunds(
        required: order.value,
        available: balance,
      ),
      OrderSide.sell when heldQuantity < order.quantity => InsufficientHoldings(
        requested: order.quantity,
        held: heldQuantity,
      ),
      _ => null,
    };
  }

  static InvalidOrder? _checkInput(OrderRequest order) {
    if (order.quantity <= 0) {
      return const InvalidOrder('Quantity must be greater than 0');
    }
    if (order.price <= 0) return const InvalidOrder('Price is not available');
    return null;
  }

  /// Executes [order] and records it in the order history, atomically.
  Future<OrderReceipt> call(OrderRequest order) async {
    final invalid = _checkInput(order);
    if (invalid != null) throw invalid;

    return _portfolio.run((tx) async {
      final balance = await tx.wallet.getBalance();
      final holding = await tx.holdings.getHolding(order.symbol);
      final heldQty = holding?.quantity ?? 0;
      final rejection = validate(
        order,
        balance: balance,
        heldQuantity: heldQty,
      );
      if (rejection != null) throw rejection;

      final value = order.value;
      final OrderReceipt receipt;
      switch (order.side) {
        case OrderSide.buy:
          final newQty = heldQty + order.quantity;
          final heldCost = heldQty * (holding?.avgCost ?? 0);
          final newAvg = roundedDiv(heldCost + value, newQty);
          await tx.holdings.saveHolding(
            Holding(symbol: order.symbol, quantity: newQty, avgCost: newAvg),
          );
          await tx.wallet.setBalance(balance - value);
          receipt = _receipt(order, balance - value, newQty, newAvg);

        case OrderSide.sell:
          final newQty = heldQty - order.quantity;
          if (newQty == 0) {
            await tx.holdings.deleteHolding(order.symbol);
          } else {
            await tx.holdings.saveHolding(
              Holding(
                symbol: order.symbol,
                quantity: newQty,
                avgCost: holding!.avgCost,
              ),
            );
          }
          await tx.wallet.setBalance(balance + value);
          receipt = _receipt(
            order,
            balance + value,
            newQty,
            newQty == 0 ? null : holding!.avgCost,
          );
      }
      await tx.orders.recordOrder(receipt);
      return receipt;
    });
  }

  OrderReceipt _receipt(OrderRequest o, int balance, int qty, int? avg) =>
      OrderReceipt(
        order: o,
        balanceAfter: balance,
        holdingQuantityAfter: qty,
        avgCostAfter: avg,
        executedAt: _clock(),
      );

  /// Integer division rounded half up, for non-negative [a] and positive [b].
  static int roundedDiv(int a, int b) => (a + b ~/ 2) ~/ b;
}
