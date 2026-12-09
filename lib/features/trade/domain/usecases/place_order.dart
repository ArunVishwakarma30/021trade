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

  Future<OrderReceipt> call(OrderRequest order) {
    if (order.quantity <= 0) {
      throw const InvalidOrder('Quantity must be greater than 0');
    }
    if (order.price <= 0) {
      throw const InvalidOrder('Price is not available');
    }

    return _portfolio.run((wallet, holdings) async {
      final balance = await wallet.getBalance();
      final holding = await holdings.getHolding(order.symbol);
      final value = order.value;

      switch (order.side) {
        case OrderSide.buy:
          if (balance < value) {
            throw InsufficientFunds(required: value, available: balance);
          }
          final heldQty = holding?.quantity ?? 0;
          final newQty = heldQty + order.quantity;
          final heldCost = heldQty * (holding?.avgCost ?? 0);
          final newAvg = roundedDiv(heldCost + value, newQty);
          await holdings.saveHolding(
            Holding(symbol: order.symbol, quantity: newQty, avgCost: newAvg),
          );
          await wallet.setBalance(balance - value);
          return _receipt(order, balance - value, newQty, newAvg);

        case OrderSide.sell:
          final heldQty = holding?.quantity ?? 0;
          if (holding == null || heldQty < order.quantity) {
            throw InsufficientHoldings(
              requested: order.quantity,
              held: heldQty,
            );
          }
          final newQty = heldQty - order.quantity;
          if (newQty == 0) {
            await holdings.deleteHolding(order.symbol);
          } else {
            await holdings.saveHolding(
              Holding(
                symbol: order.symbol,
                quantity: newQty,
                avgCost: holding.avgCost,
              ),
            );
          }
          await wallet.setBalance(balance + value);
          return _receipt(
            order,
            balance + value,
            newQty,
            newQty == 0 ? null : holding.avgCost,
          );
      }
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
