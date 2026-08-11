import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../cart/domain/cart.dart';
import '../../domain/order_factory.dart';
import '../../domain/orders_repository.dart';
import 'orders_state.dart';

/// Owns locally persisted order history.
///
/// It knows nothing about the cart's live state or about validation — it is
/// told when an order was accepted and records it.
class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit(this._repository, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now,
      super(const OrdersState());

  final OrdersRepository _repository;

  /// Injected so order timestamps are deterministic in tests.
  final DateTime Function() _clock;

  Future<void> load() async {
    emit(state.copyWith(ordersState: state.ordersState.toLoading()));
    final result = await _repository.getOrders();
    result.when(
      success: (orders) => emit(
        state.copyWith(ordersState: state.ordersState.toSuccess(orders)),
      ),
      failure: (failure) => emit(
        state.copyWith(
          ordersState: state.ordersState.toFailure(failure.message),
        ),
      ),
    );
  }

  /// Records an order the server has already accepted.
  Future<void> recordPlacedOrder({
    required String orderId,
    required Cart cart,
  }) async {
    final order = OrderFactory.fromCart(
      orderId: orderId,
      cart: cart,
      placedAt: _clock(),
    );
    final history = [order, ...state.orders];

    final result = await _repository.addOrder(order);
    result.when(
      success: (_) => emit(
        state.copyWith(ordersState: state.ordersState.toSuccess(history)),
      ),
      // The order itself succeeded; only the local history write failed. The
      // slice therefore carries both: the order is in the list *and* an
      // error is attached, which the screen shows as a warning above intact
      // content rather than as a failure page.
      failure: (failure) => emit(
        state.copyWith(
          ordersState: state.ordersState
              .withData(history)
              .toFailure(failure.message),
        ),
      ),
    );
  }
}
