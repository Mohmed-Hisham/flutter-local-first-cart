import '../../cart/domain/cart.dart';
import 'order.dart';

/// Builds the historical record of an accepted order from the cart that was
/// submitted.
///
/// Lives in the domain because the snapshot rule matters: the order freezes
/// the names, prices and total that were actually charged, so later catalog
/// changes can never rewrite history.
abstract final class OrderFactory {
  static Order fromCart({
    required String orderId,
    required Cart cart,
    required DateTime placedAt,
  }) {
    return Order(
      id: orderId,
      placedAt: placedAt,
      totalCents: cart.totalCents,
      lines: [
        for (final item in cart.items)
          OrderLine(
            productId: item.productId,
            name: item.name,
            unitPriceCents: item.unitPriceCents,
            quantity: item.quantity,
            icon: item.icon,
          ),
      ],
    );
  }
}
