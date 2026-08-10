import 'package:equatable/equatable.dart';

import '../../cart/domain/product_quantity.dart';
import '../../products/domain/product.dart';
import 'order.dart';

/// Why a previous order line could not be reordered.
enum ReorderSkipReason { noLongerSold, outOfStock }

class SkippedLine extends Equatable {
  const SkippedLine(this.line, this.reason);

  final OrderLine line;
  final ReorderSkipReason reason;

  @override
  List<Object?> get props => [line, reason];
}

/// What a reorder will do, decided before the cart is touched.
class ReorderPlan extends Equatable {
  const ReorderPlan({required this.additions, required this.skipped});

  final List<ProductQuantity> additions;
  final List<SkippedLine> skipped;

  bool get isEmpty => additions.isEmpty;
  bool get isPartial => additions.isNotEmpty && skipped.isNotEmpty;

  @override
  List<Object?> get props => [additions, skipped];
}

/// Turns a past order into cart additions.
///
/// Reorder is a **local** operation: it consults the catalog the client
/// already holds in memory and never calls the server. Server truth arrives
/// later, when the user validates the cart — which is exactly the distinction
/// this project is about.
///
/// Prices and stock come from the current catalog entry, not from the order,
/// so reordering never resurrects a stale price. Lines whose product has
/// disappeared or sold out are reported as [skipped] instead of being
/// silently dropped.
abstract final class ReorderPlanner {
  static ReorderPlan plan({
    required Order order,
    required List<Product> catalog,
  }) {
    final byId = {for (final product in catalog) product.id: product};

    final additions = <ProductQuantity>[];
    final skipped = <SkippedLine>[];

    for (final line in order.lines) {
      final product = byId[line.productId];
      if (product == null) {
        skipped.add(SkippedLine(line, ReorderSkipReason.noLongerSold));
        continue;
      }
      if (!product.canBeAdded) {
        skipped.add(SkippedLine(line, ReorderSkipReason.outOfStock));
        continue;
      }
      additions.add(ProductQuantity(product, line.quantity));
    }
    return ReorderPlan(additions: additions, skipped: skipped);
  }
}
