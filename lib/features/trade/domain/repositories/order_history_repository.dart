import '../entities/order.dart';
import '../entities/order_record.dart';

abstract class OrderHistoryRepository {
  /// Stores an executed order and returns its id.
  Future<int> recordOrder(OrderReceipt receipt);

  /// All executed orders, newest first.
  Future<List<OrderRecord>> getOrders();
}
