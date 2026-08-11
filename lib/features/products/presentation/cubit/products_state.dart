import 'package:equatable/equatable.dart';

import '../../../../core/state/async_state.dart';
import '../../domain/product.dart';

class ProductsState extends Equatable {
  const ProductsState({
    this.productsState = const AsyncState<List<Product>>.initial(),
  });

  final AsyncState<List<Product>> productsState;

  /// Convenience accessor — the catalog, or empty before the first load.
  List<Product> get products => productsState.data ?? const [];

  /// True once a load has settled with an empty catalog.
  bool get isEmpty => productsState.isSuccess && products.isEmpty;

  /// True when the catalog is usable — reorder checks this before planning.
  bool get isLoaded => productsState.isSuccess;

  ProductsState copyWith({AsyncState<List<Product>>? productsState}) {
    return ProductsState(productsState: productsState ?? this.productsState);
  }

  @override
  List<Object?> get props => [productsState];
}
