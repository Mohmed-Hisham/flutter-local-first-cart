import 'package:equatable/equatable.dart';

import '../../products/domain/product.dart';

/// A "add this product, this many times" instruction.
///
/// Lets callers (notably reorder) hand the cart a whole batch of additions
/// without knowing anything about how the cart merges them.
class ProductQuantity extends Equatable {
  const ProductQuantity(this.product, this.quantity);

  final Product product;
  final int quantity;

  @override
  List<Object?> get props => [product, quantity];
}
