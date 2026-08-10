import 'package:equatable/equatable.dart';

/// A line in the local cart.
///
/// The item deliberately stores a **product snapshot** (name, price, icon,
/// known stock) rather than only a product id. Two reasons:
///
/// 1. The cart must render instantly at startup, from local storage alone,
///    without waiting for a catalog fetch to resolve names and prices.
/// 2. Reconciliation needs to show "you saw $89.00, the server now says
///    $107.00" — which is only possible if the price the user actually saw
///    was persisted alongside the quantity.
///
/// The snapshot is explicitly *not* treated as truth: it is what the client
/// last knew, and server validation is what corrects it.
class CartItem extends Equatable {
  const CartItem({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    required this.icon,
    required this.knownStock,
  });

  final String productId;
  final String name;

  /// Price the user saw when the item was added, in cents.
  final int unitPriceCents;
  final int quantity;
  final String icon;

  /// Stock as of the last catalog read. Used only to clamp local increments;
  /// the server has the final word.
  final int knownStock;

  int get lineTotalCents => unitPriceCents * quantity;

  CartItem copyWith({int? unitPriceCents, int? quantity, int? knownStock}) {
    return CartItem(
      productId: productId,
      name: name,
      unitPriceCents: unitPriceCents ?? this.unitPriceCents,
      quantity: quantity ?? this.quantity,
      icon: icon,
      knownStock: knownStock ?? this.knownStock,
    );
  }

  @override
  List<Object?> get props => [
    productId,
    name,
    unitPriceCents,
    quantity,
    icon,
    knownStock,
  ];
}
