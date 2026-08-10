import '../domain/order.dart';

/// Persistence shape of an order. Same policy as the cart DTO: malformed
/// records return null and are dropped rather than crashing history.
class OrderDto {
  const OrderDto({
    required this.id,
    required this.placedAtMs,
    required this.totalCents,
    required this.lines,
  });

  factory OrderDto.fromEntity(Order order) => OrderDto(
    id: order.id,
    placedAtMs: order.placedAt.millisecondsSinceEpoch,
    totalCents: order.totalCents,
    lines: order.lines.map(OrderLineDto.fromEntity).toList(),
  );

  static OrderDto? fromStorage(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);

    final id = map['id'];
    final placedAtMs = map['placedAtMs'];
    if (id is! String || id.isEmpty) return null;
    if (placedAtMs is! int) return null;

    final lines = (map['lines'] is List ? map['lines'] as List : const [])
        .map(OrderLineDto.fromStorage)
        .whereType<OrderLineDto>()
        .toList();
    if (lines.isEmpty) return null;

    return OrderDto(
      id: id,
      placedAtMs: placedAtMs,
      totalCents: map['totalCents'] is int ? map['totalCents'] as int : 0,
      lines: lines,
    );
  }

  final String id;
  final int placedAtMs;
  final int totalCents;
  final List<OrderLineDto> lines;

  Map<String, dynamic> toStorage() => {
    'id': id,
    'placedAtMs': placedAtMs,
    'totalCents': totalCents,
    'lines': lines.map((line) => line.toStorage()).toList(),
  };

  Order toEntity() => Order(
    id: id,
    placedAt: DateTime.fromMillisecondsSinceEpoch(placedAtMs),
    totalCents: totalCents,
    lines: lines.map((line) => line.toEntity()).toList(),
  );
}

class OrderLineDto {
  const OrderLineDto({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    required this.icon,
  });

  factory OrderLineDto.fromEntity(OrderLine line) => OrderLineDto(
    productId: line.productId,
    name: line.name,
    unitPriceCents: line.unitPriceCents,
    quantity: line.quantity,
    icon: line.icon,
  );

  static OrderLineDto? fromStorage(Object? raw) {
    if (raw is! Map) return null;
    final map = Map<String, dynamic>.from(raw);

    final productId = map['productId'];
    final quantity = map['quantity'];
    if (productId is! String || productId.isEmpty) return null;
    if (quantity is! int || quantity <= 0) return null;

    return OrderLineDto(
      productId: productId,
      name: map['name'] is String ? map['name'] as String : 'Unknown product',
      unitPriceCents: map['unitPriceCents'] is int
          ? map['unitPriceCents'] as int
          : 0,
      quantity: quantity,
      icon: map['icon'] is String ? map['icon'] as String : 'generic',
    );
  }

  final String productId;
  final String name;
  final int unitPriceCents;
  final int quantity;
  final String icon;

  Map<String, dynamic> toStorage() => {
    'productId': productId,
    'name': name,
    'unitPriceCents': unitPriceCents,
    'quantity': quantity,
    'icon': icon,
  };

  OrderLine toEntity() => OrderLine(
    productId: productId,
    name: name,
    unitPriceCents: unitPriceCents,
    quantity: quantity,
    icon: icon,
  );
}
