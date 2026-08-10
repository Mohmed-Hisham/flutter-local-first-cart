import 'package:equatable/equatable.dart';

/// How a single cart line compares against server truth.
enum LineVerdictKind {
  /// Server agrees with the local line: available, in stock, price matches.
  valid,

  /// Product exists and is available, but less stock than requested.
  quantityReduced,

  /// Product and quantity are fine, but the price moved.
  priceChanged,

  /// Product is discontinued or fully out of stock.
  unavailable,

  /// Product id is unknown to the server (e.g. removed from the catalog
  /// after being persisted in a local cart or an old order).
  notFound,
}

/// The server's verdict on one cart line, paired with what the client
/// locally believed. Holding both sides is what lets the UI render a
/// before/after diff instead of a bare error string.
class LineVerdict extends Equatable {
  const LineVerdict({
    required this.productId,
    required this.name,
    required this.kind,
    required this.requestedQuantity,
    required this.approvedQuantity,
    required this.localUnitPriceCents,
    required this.serverUnitPriceCents,
  });

  final String productId;
  final String name;
  final LineVerdictKind kind;
  final int requestedQuantity;

  /// Quantity the server is willing to fulfil (0 when unavailable).
  final int approvedQuantity;

  /// Price the client had cached — i.e. the price the user was shown.
  final int localUnitPriceCents;

  /// Authoritative price, or null when the product no longer exists.
  final int? serverUnitPriceCents;

  bool get isValid => kind == LineVerdictKind.valid;

  /// Lines that cannot be fulfilled at all and must leave the cart.
  bool get isDropped =>
      kind == LineVerdictKind.unavailable || kind == LineVerdictKind.notFound;

  int get priceDeltaCents =>
      (serverUnitPriceCents ?? localUnitPriceCents) - localUnitPriceCents;

  @override
  List<Object?> get props => [
    productId,
    name,
    kind,
    requestedQuantity,
    approvedQuantity,
    localUnitPriceCents,
    serverUnitPriceCents,
  ];
}

/// The full result of a cart validation round-trip.
class CartValidation extends Equatable {
  const CartValidation(this.verdicts);

  final List<LineVerdict> verdicts;

  /// True when every line was accepted as-is — checkout can proceed without
  /// showing the user anything.
  bool get isFullyValid => verdicts.every((v) => v.isValid);

  List<LineVerdict> get conflicts => verdicts.where((v) => !v.isValid).toList();

  bool get hasDroppedItems => verdicts.any((v) => v.isDropped);

  @override
  List<Object?> get props => [verdicts];
}
