import '../../../core/storage/local_storage.dart';
import '../domain/order.dart';
import 'order_dto.dart';

class OrdersLocalDataSource {
  const OrdersLocalDataSource(this._storage);

  static const String _ordersKey = 'orders.history';

  /// History is capped so the box cannot grow without bound in a demo app.
  static const int _maxOrders = 20;

  final LocalStorage _storage;

  /// Newest first.
  List<Order> readOrders() {
    final raw = _storage.read(_ordersKey);
    if (raw is! List) return const [];
    final orders = raw
        .map(OrderDto.fromStorage)
        .whereType<OrderDto>()
        .map((dto) => dto.toEntity())
        .toList();
    orders.sort((a, b) => b.placedAt.compareTo(a.placedAt));
    return orders;
  }

  Future<void> appendOrder(Order order) {
    final orders = [order, ...readOrders()].take(_maxOrders).toList();
    return _storage.write(
      _ordersKey,
      orders.map((o) => OrderDto.fromEntity(o).toStorage()).toList(),
    );
  }
}
