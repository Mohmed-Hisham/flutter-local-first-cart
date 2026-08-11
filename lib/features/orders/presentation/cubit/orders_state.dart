import 'package:equatable/equatable.dart';

import '../../../../core/state/async_state.dart';
import '../../domain/order.dart';

class OrdersState extends Equatable {
  const OrdersState({
    this.ordersState = const AsyncState<List<Order>>.initial(),
  });

  /// Newest first.
  final AsyncState<List<Order>> ordersState;

  List<Order> get orders => ordersState.data ?? const [];

  bool get isEmpty => ordersState.isSuccess && orders.isEmpty;

  OrdersState copyWith({AsyncState<List<Order>>? ordersState}) {
    return OrdersState(ordersState: ordersState ?? this.ordersState);
  }

  @override
  List<Object?> get props => [ordersState];
}
