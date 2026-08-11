import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/products_repository.dart';
import 'products_state.dart';

/// Owns catalog browsing only. It holds no cart state — adding to the cart
/// is the [CartCubit]'s job, so the two can evolve independently.
class ProductsCubit extends Cubit<ProductsState> {
  ProductsCubit(this._repository) : super(const ProductsState());

  final ProductsRepository _repository;

  Future<void> load() async {
    // toLoading keeps any catalog already on screen, so pull-to-refresh does
    // not blank the list while the reload is in flight.
    emit(state.copyWith(productsState: state.productsState.toLoading()));
    final result = await _repository.getProducts();
    result.when(
      success: (products) => emit(
        state.copyWith(productsState: state.productsState.toSuccess(products)),
      ),
      failure: (failure) => emit(
        state.copyWith(
          productsState: state.productsState.toFailure(failure.message),
        ),
      ),
    );
  }
}
