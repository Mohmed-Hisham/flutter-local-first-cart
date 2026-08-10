import '../../../core/result/result.dart';
import 'order.dart';

/// Order history, persisted locally.
///
/// The history is written by this client when an order is accepted; it is not
/// fetched from the server. That keeps the demo self-contained and makes the
/// reorder flow work from local data alone.
abstract interface class OrdersRepository {
  /// Newest first.
  Future<Result<List<Order>>> getOrders();

  Future<Result<void>> addOrder(Order order);
}
