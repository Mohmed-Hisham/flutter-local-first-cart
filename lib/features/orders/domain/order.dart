import 'package:equatable/equatable.dart';

/// One line of a placed order, frozen at the moment the server accepted it.
///
/// Order lines are a historical record: unlike cart items they are never
/// updated, which is why they keep no stock information.
class OrderLine extends Equatable {
  const OrderLine({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
    required this.icon,
  });

  final String productId;
  final String name;
  final int unitPriceCents;
  final int quantity;
  final String icon;

  int get lineTotalCents => unitPriceCents * quantity;

  @override
  List<Object?> get props => [productId, name, unitPriceCents, quantity, icon];
}

class Order extends Equatable {
  const Order({
    required this.id,
    required this.placedAt,
    required this.lines,
    required this.totalCents,
  });

  final String id;
  final DateTime placedAt;
  final List<OrderLine> lines;

  /// Stored rather than derived: it is the amount that was actually charged,
  /// including shipping, and must not change if prices later move.
  final int totalCents;

  int get itemCount => lines.fold(0, (sum, line) => sum + line.quantity);

  @override
  List<Object?> get props => [id, placedAt, lines, totalCents];
}
