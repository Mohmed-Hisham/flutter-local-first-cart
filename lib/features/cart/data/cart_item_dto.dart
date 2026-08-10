import '../domain/cart_item.dart';

/// Persistence shape of a cart line.
///
/// Stored as plain JSON-compatible maps rather than through generated Hive
/// TypeAdapters: the schema is tiny, and a map keeps the stored data readable
/// and forward-compatible (a new nullable field does not invalidate existing
/// carts). [fromStorage] returns null for anything malformed, so a single
/// corrupt line cannot take down the whole cart.
class CartItemDto {
  const CartItemDto({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    required this.icon,
    required this.knownStock,
  });

  factory CartItemDto.fromEntity(CartItem item) => CartItemDto(
    productId: item.productId,
    name: item.name,
    unitPriceCents: item.unitPriceCents,
    quantity: item.quantity,
    icon: item.icon,
    knownStock: item.knownStock,
  );

  /// Returns null when the record is unusable (wrong shape, missing id, or a
  /// non-positive quantity). Callers drop nulls rather than throwing.
  static CartItemDto? fromStorage(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);

    final productId = map['productId'];
    final quantity = map['quantity'];
    final unitPrice = map['unitPriceCents'];
    if (productId is! String || productId.isEmpty) return null;
    if (quantity is! int || quantity <= 0) return null;
    if (unitPrice is! int || unitPrice < 0) return null;

    return CartItemDto(
      productId: productId,
      name: map['name'] is String ? map['name'] as String : 'Unknown product',
      unitPriceCents: unitPrice,
      quantity: quantity,
      icon: map['icon'] is String ? map['icon'] as String : 'generic',
      knownStock: map['knownStock'] is int
          ? map['knownStock'] as int
          : quantity,
    );
  }

  final String productId;
  final String name;
  final int unitPriceCents;
  final int quantity;
  final String icon;
  final int knownStock;

  Map<String, dynamic> toStorage() => {
    'productId': productId,
    'name': name,
    'unitPriceCents': unitPriceCents,
    'quantity': quantity,
    'icon': icon,
    'knownStock': knownStock,
  };

  CartItem toEntity() => CartItem(
    productId: productId,
    name: name,
    unitPriceCents: unitPriceCents,
    quantity: quantity,
    icon: icon,
    knownStock: knownStock,
  );
}
