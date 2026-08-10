import '../domain/cart.dart';
import '../domain/cart_validation.dart';

/// Parses the server's per-line validation payload.
///
/// The server reports raw facts (exists / available / approvedQuantity /
/// currentUnitPriceCents); classifying them into a [LineVerdictKind] is a
/// client decision and happens here, once, so the UI and the reconciler share
/// one interpretation.
class LineVerdictDto {
  const LineVerdictDto({
    required this.productId,
    required this.exists,
    required this.available,
    required this.requestedQuantity,
    required this.approvedQuantity,
    required this.currentUnitPriceCents,
  });

  factory LineVerdictDto.fromJson(Map<String, dynamic> json) => LineVerdictDto(
    productId: json['productId'] as String? ?? '',
    exists: json['exists'] as bool? ?? false,
    available: json['available'] as bool? ?? false,
    requestedQuantity: json['requestedQuantity'] as int? ?? 0,
    approvedQuantity: json['approvedQuantity'] as int? ?? 0,
    currentUnitPriceCents: json['currentUnitPriceCents'] as int?,
  );

  final String productId;
  final bool exists;
  final bool available;
  final int requestedQuantity;
  final int approvedQuantity;
  final int? currentUnitPriceCents;

  /// Needs the local [cart] to recover the name and the price the user saw,
  /// which the server does not send back.
  LineVerdict toEntity(Cart cart) {
    final localItem = cart.findItem(productId);
    final localPrice = localItem?.unitPriceCents ?? currentUnitPriceCents ?? 0;
    return LineVerdict(
      productId: productId,
      name: localItem?.name ?? 'Unknown product',
      kind: _classify(localPrice),
      requestedQuantity: requestedQuantity,
      approvedQuantity: approvedQuantity,
      localUnitPriceCents: localPrice,
      serverUnitPriceCents: currentUnitPriceCents,
    );
  }

  /// Precedence matters: a missing product outranks an unavailable one, which
  /// outranks a stock shortfall, which outranks a price move. Only the most
  /// blocking problem is reported per line.
  LineVerdictKind _classify(int localPrice) {
    if (!exists) return LineVerdictKind.notFound;
    if (!available || approvedQuantity <= 0) {
      return LineVerdictKind.unavailable;
    }
    if (approvedQuantity < requestedQuantity) {
      return LineVerdictKind.quantityReduced;
    }
    if (currentUnitPriceCents != null && currentUnitPriceCents != localPrice) {
      return LineVerdictKind.priceChanged;
    }
    return LineVerdictKind.valid;
  }
}

class CartValidationDto {
  const CartValidationDto(this.items);

  factory CartValidationDto.fromJson(Map<String, dynamic> json) {
    final items = (json['items'] as List<dynamic>? ?? const [])
        .cast<Map<String, dynamic>>()
        .map(LineVerdictDto.fromJson)
        .toList();
    return CartValidationDto(items);
  }

  final List<LineVerdictDto> items;

  CartValidation toEntity(Cart cart) =>
      CartValidation(items.map((dto) => dto.toEntity(cart)).toList());
}
