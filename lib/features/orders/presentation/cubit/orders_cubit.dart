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
    emit(state.copyWith(status: OrdersStatus.loading));
    final result = await _repository.getOrders();
    result.when(
      success: (orders) =>
          emit(state.copyWith(status: OrdersStatus.success, orders: orders)),
      failure: (failure) => emit(
        state.copyWith(
          status: OrdersStatus.failure,
          errorMessage: failure.message,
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
    final result = await _repository.addOrder(order);
    result.when(
      success: (_) => emit(
        state.copyWith(
          status: OrdersStatus.success,
          orders: [order, ...state.orders],
        ),
      ),
      // The order itself succeeded; only the local history write failed, so
      // the order is still shown for this session.
      failure: (failure) => emit(
        state.copyWith(
          status: OrdersStatus.success,
          orders: [order, ...state.orders],
          errorMessage: failure.message,
        ),
      ),
    );
  }
}
