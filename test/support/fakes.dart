import 'package:local_first_cart/core/errors/app_exceptions.dart';
import 'package:local_first_cart/core/storage/local_storage.dart';
import 'package:local_first_cart/features/cart/domain/cart_item.dart';
import 'package:local_first_cart/features/orders/domain/order.dart';
import 'package:local_first_cart/features/products/domain/product.dart';

/// In-memory [LocalStorage] with switchable failures, so persistence
/// behaviour can be tested without opening a real Hive box.
class FakeLocalStorage implements LocalStorage {
  FakeLocalStorage([Map<String, Object?>? seed]) : store = {...?seed};

  final Map<String, Object?> store;

  bool failReads = false;
  bool failWrites = false;

  @override
  Object? read(String key) {
    if (failReads) throw const StorageException('read failed');
    return store[key];
  }

  @override
  Future<void> write(String key, Object? value) async {
    if (failWrites) throw const StorageException('write failed');
    // A real box write is asynchronous; the gap is what lets tests observe
    // that state is emitted before persistence completes.
    await Future<void>.delayed(Duration.zero);
    store[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failWrites) throw const StorageException('delete failed');
    await Future<void>.delayed(Duration.zero);
    store.remove(key);
  }
}

Product buildProduct({
  String id = 'p1',
  String name = 'Test Product',
  int unitPriceCents = 1000,
  int stock = 10,
  bool available = true,
}) {
  return Product(
    id: id,
    name: name,
    description: 'A product used in tests.',
    unitPriceCents: unitPriceCents,
    stock: stock,
    available: available,
    icon: 'generic',
  );
}

CartItem buildCartItem({
  String productId = 'p1',
  String name = 'Test Product',
  int unitPriceCents = 1000,
  int quantity = 1,
  int knownStock = 10,
}) {
  return CartItem(
    productId: productId,
    name: name,
    unitPriceCents: unitPriceCents,
    quantity: quantity,
    icon: 'generic',
    knownStock: knownStock,
  );
}

Order buildOrder({
  String id = 'ORD-1',
  DateTime? placedAt,
  List<OrderLine>? lines,
  int totalCents = 1000,
}) {
  return Order(
    id: id,
    placedAt: placedAt ?? DateTime.utc(2026, 1, 1),
    totalCents: totalCents,
    lines:
        lines ??
        const [
          OrderLine(
            productId: 'p1',
            name: 'Test Product',
            unitPriceCents: 1000,
            quantity: 2,
            icon: 'generic',
          ),
        ],
  );
}
