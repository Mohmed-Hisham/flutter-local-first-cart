import '../../../core/storage/local_storage.dart';
import '../domain/cart.dart';
import 'cart_item_dto.dart';

/// Reads and writes the cart to local storage.
///
/// Corruption policy: unreadable *lines* are skipped, and an unreadable
/// *cart* falls back to empty. Losing a cart is bad; crashing at startup and
/// never recovering is worse, and the stored value is not authoritative
/// anyway — the server re-validates it before any order is placed.
class CartLocalDataSource {
  const CartLocalDataSource(this._storage);

  static const String _cartKey = 'cart.items';

  final LocalStorage _storage;

  Cart readCart() {
    final raw = _storage.read(_cartKey);
    if (raw is! List) return const Cart.empty();

    final items = raw
        .map(CartItemDto.fromStorage)
        .where((dto) => dto != null)
        .map((dto) => dto!.toEntity())
        .toList();
    return Cart(items);
  }

  Future<void> writeCart(Cart cart) {
    final payload = cart.items
        .map((item) => CartItemDto.fromEntity(item).toStorage())
        .toList();
    return _storage.write(_cartKey, payload);
  }

  Future<void> clearCart() => _storage.delete(_cartKey);
}
