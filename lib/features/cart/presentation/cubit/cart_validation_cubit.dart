import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/cart.dart';
import '../../domain/cart_repository.dart';
import 'cart_validation_state.dart';

/// Owns the *server conversation* about the cart, and nothing else.
///
/// It is deliberately separate from [CartCubit]: the cart must stay
/// interactive while a validation request is in flight, and a failed request
/// must not be able to touch cart state. This cubit therefore never mutates
/// the cart — it reports verdicts, and the user's chosen action is dispatched
/// to [CartCubit] by the screen.
class CartValidationCubit extends Cubit<CartValidationState> {
  CartValidationCubit(this._repository) : super(const CartValidationState());

  final CartRepository _repository;

  /// Checks the cart against server truth without ordering anything.
  Future<void> validate(Cart cart) async {
    if (state.isBusy) return;
    if (cart.isEmpty) {
      emit(
        const CartValidationState(
          status: ValidationStatus.failed,
          errorMessage: 'Your cart is empty.',
        ),
      );
      return;
    }
    emit(const CartValidationState(status: ValidationStatus.inProgress));

    final result = await _repository.validate(cart);
    result.when(
      success: (validation) => emit(
        CartValidationState(
          status: validation.isFullyValid
              ? ValidationStatus.approved
              : ValidationStatus.conflicted,
          validation: validation,
        ),
      ),
      failure: (failure) => emit(
        CartValidationState(
          status: ValidationStatus.failed,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  /// Submits the order. The server re-validates as part of placing it, so a
  /// cart that was approved a minute ago can still come back conflicted —
  /// that rejection is surfaced the same way as a validation conflict.
  Future<void> placeOrder(Cart cart) async {
    if (state.isBusy) return;
    if (cart.isEmpty) {
      emit(
        const CartValidationState(
          status: ValidationStatus.failed,
          errorMessage: 'Your cart is empty.',
        ),
      );
      return;
    }
    emit(const CartValidationState(status: ValidationStatus.inProgress));

    final result = await _repository.placeOrder(cart);
    result.when(
      success: (placement) => emit(switch (placement) {
        OrderAccepted(orderId: final id) => CartValidationState(
          status: ValidationStatus.ordered,
          orderId: id,
        ),
        OrderRejected(validation: final validation) => CartValidationState(
          status: ValidationStatus.conflicted,
          validation: validation,
        ),
      }),
      failure: (failure) => emit(
        CartValidationState(
          status: ValidationStatus.failed,
          errorMessage: failure.message,
        ),
      ),
    );
  }

  /// Clears the last verdict — called after the user reconciles, so the
  /// screen does not keep showing a diff that no longer applies.
  void reset() => emit(const CartValidationState());
}
