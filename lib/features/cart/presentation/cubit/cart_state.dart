import 'package:equatable/equatable.dart';

import '../../domain/cart.dart';

enum CartStatus {
  /// Before the persisted cart has been read.
  initial,

  /// Reading the persisted cart at startup.
  restoring,

  /// Cart is usable. This is the state for *every* local mutation — local
  /// operations never put the cart into a loading state.
  ready,

  /// The persisted cart could not be read at all.
  restoreFailed,
}

/// One-shot feedback for the UI (snackbars). [nonce] makes two identical
/// consecutive messages compare unequal so the listener fires for both.
class CartFeedback extends Equatable {
  const CartFeedback({
    required this.message,
    required this.nonce,
    this.isError = false,
  });

  final String message;
  final int nonce;
  final bool isError;

  @override
  List<Object?> get props => [message, nonce, isError];
}

class CartState extends Equatable {
  const CartState({
    this.status = CartStatus.initial,
    this.cart = const Cart.empty(),
    this.feedback,
    this.persistenceError,
  });

  final CartStatus status;
  final Cart cart;
  final CartFeedback? feedback;

  /// Set when a local mutation was applied in memory but could not be
  /// written to disk. The cart stays usable; the UI warns that it may not
  /// survive a restart.
  final String? persistenceError;

  bool get isEmpty => cart.isEmpty;

  CartState copyWith({
    CartStatus? status,
    Cart? cart,
    CartFeedback? feedback,
    String? persistenceError,
    bool clearPersistenceError = false,
  }) {
    return CartState(
      status: status ?? this.status,
      cart: cart ?? this.cart,
      feedback: feedback ?? this.feedback,
      persistenceError: clearPersistenceError
          ? null
          : (persistenceError ?? this.persistenceError),
    );
  }

  @override
  List<Object?> get props => [status, cart, feedback, persistenceError];
}
