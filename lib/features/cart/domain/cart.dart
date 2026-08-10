import 'package:equatable/equatable.dart';

import '../../products/domain/product.dart';
import 'cart_item.dart';

/// The cart aggregate: an immutable value object that owns **all** cart
/// business rules.
///
/// Every mutation returns a new [Cart]. Nothing here touches storage, the
/// network, or Flutter — which is what makes the rules directly unit-testable
/// and keeps them out of widgets and cubits. The cubit's job is to call these
/// methods, persist the result, and emit it.
class Cart extends Equatable {
  const Cart(this.items);

  const Cart.empty() : items = const [];

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;
  bool get isNotEmpty => items.isNotEmpty;

  /// Total number of units (not lines) — what the badge shows.
  int get totalQuantity => items.fold(0, (sum, item) => sum + item.quantity);

  /// Derived from the items on every read; never stored, so it can never
  /// drift out of sync with the lines.
  int get subtotalCents =>
      items.fold(0, (sum, item) => sum + item.lineTotalCents);

  /// Flat shipping, waived above a threshold. Kept here rather than in the
  /// UI so the checkout screen and any test agree by construction.
  int get shippingCents {
    if (isEmpty || subtotalCents >= freeShippingThresholdCents) return 0;
    return flatShippingCents;
  }

  int get totalCents => subtotalCents + shippingCents;

  static const int flatShippingCents = 799;
  static const int freeShippingThresholdCents = 15000;

  /// Hard ceiling per line, independent of stock — guards against a runaway
  /// long-press on the increment button.
  static const int maxQuantityPerLine = 99;

  CartItem? findItem(String productId) {
    for (final item in items) {
      if (item.productId == productId) return item;
    }
    return null;
  }

  bool contains(String productId) => findItem(productId) != null;

  int quantityOf(String productId) => findItem(productId)?.quantity ?? 0;

  /// Adds [quantity] of [product].
  ///
  /// Rules:
  /// * Adding a product already in the cart increases its quantity rather
  ///   than creating a second line.
  /// * The line is clamped to the locally known stock and to
  ///   [maxQuantityPerLine].
  /// * Unavailable / out-of-stock products are rejected (cart unchanged).
  /// * The snapshot (price, stock) is refreshed from the product being added,
  ///   so a re-add after a catalog refresh picks up the newer price.
  Cart addProduct(Product product, {int quantity = 1}) {
    if (quantity <= 0 || !product.canBeAdded) return this;

    final existing = findItem(product.id);
    final ceiling = _ceilingFor(product.stock);

    if (existing == null) {
      final clamped = quantity.clamp(1, ceiling);
      return Cart([
        ...items,
        CartItem(
          productId: product.id,
          name: product.name,
          unitPriceCents: product.unitPriceCents,
          quantity: clamped,
          icon: product.icon,
          knownStock: product.stock,
        ),
      ]);
    }

    final merged = (existing.quantity + quantity).clamp(1, ceiling);
    return _replace(
      existing.copyWith(
        quantity: merged,
        unitPriceCents: product.unitPriceCents,
        knownStock: product.stock,
      ),
    );
  }

  /// Sets an absolute quantity. A quantity of zero or less removes the line;
  /// it can never go negative.
  Cart setQuantity(String productId, int quantity) {
    final existing = findItem(productId);
    if (existing == null) return this;
    if (quantity <= 0) return removeProduct(productId);
    final clamped = quantity.clamp(1, _ceilingFor(existing.knownStock));
    if (clamped == existing.quantity) return this;
    return _replace(existing.copyWith(quantity: clamped));
  }

  Cart increment(String productId) =>
      setQuantity(productId, quantityOf(productId) + 1);

  /// Decrementing the last unit removes the line entirely.
  Cart decrement(String productId) =>
      setQuantity(productId, quantityOf(productId) - 1);

  Cart removeProduct(String productId) =>
      Cart(items.where((item) => item.productId != productId).toList());

  Cart clear() => const Cart.empty();

  int _ceilingFor(int stock) {
    final byStock = stock <= 0 ? 1 : stock;
    return byStock < maxQuantityPerLine ? byStock : maxQuantityPerLine;
  }

  Cart _replace(CartItem updated) {
    return Cart([
      for (final item in items)
        if (item.productId == updated.productId) updated else item,
    ]);
  }

  @override
  List<Object?> get props => [items];
}
