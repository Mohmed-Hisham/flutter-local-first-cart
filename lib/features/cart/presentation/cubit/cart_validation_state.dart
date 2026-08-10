import 'package:equatable/equatable.dart';

import '../../domain/cart_validation.dart';

enum ValidationStatus {
  idle,

  /// A server round-trip is in flight (validation or order placement).
  inProgress,

  /// Server accepted every line — checkout may proceed.
  approved,

  /// Server disagreed with the local cart; [validation] holds the diff.
  conflicted,

  /// The order was accepted and [orderId] was issued.
  ordered,

  /// The round-trip itself failed (network/storage/etc). The local cart is
  /// untouched.
  failed,
}

class CartValidationState extends Equatable {
  const CartValidationState({
    this.status = ValidationStatus.idle,
    this.validation,
    this.orderId,
    this.errorMessage,
  });

  final ValidationStatus status;

  /// The last verdict set from the server. Retained while the user decides
  /// how to reconcile.
  final CartValidation? validation;
  final String? orderId;
  final String? errorMessage;

  bool get isBusy => status == ValidationStatus.inProgress;

  @override
  List<Object?> get props => [status, validation, orderId, errorMessage];
}
