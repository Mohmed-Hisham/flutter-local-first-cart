import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/products_repository.dart';
import 'products_state.dart';

/// Owns catalog browsing only. It holds no cart state — adding to the cart
/// is the [CartCubit]'s job, so the two can evolve independently.
class ProductsCubit extends Cubit<ProductsState> {
  ProductsCubit(this._repository) : super(const ProductsState());

  final ProductsRepository _repository;

  Future<void> load() async {
    emit(state.copyWith(status: ProductsStatus.loading));
    final result = await _repository.getProducts();
    result.when(
      success: (products) => emit(
        state.copyWith(status: ProductsStatus.success, products: products),
      ),
      failure: (failure) => emit(
        state.copyWith(
          status: ProductsStatus.failure,
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
