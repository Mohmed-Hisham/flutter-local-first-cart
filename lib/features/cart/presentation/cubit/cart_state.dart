import 'package:equatable/equatable.dart';

import '../../../../core/state/async_state.dart';
import '../../domain/cart.dart';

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

/// State of the local cart.
///
/// [cartState] is an async slice only because of one operation: reading the
/// persisted cart at startup. Every *mutation* is local and synchronous, so
/// it patches the slice with [AsyncState.withData] and never touches the
/// loading flag — a cart edit must not look like a reload.
///
/// A failed **read** leaves the slice with an error and no data, so the
/// screen shows a recovery view. A failed **write** is different in kind:
/// the cart is still correct in memory and fully usable, so it surfaces
/// through [persistenceError] as a warning rather than an error state.
class CartState extends Equatable {
  const CartState({
    this.cartState = const AsyncState<Cart>.initial(),
    this.feedback,
    this.persistenceError,
  });

  final AsyncState<Cart> cartState;
  final CartFeedback? feedback;

  /// Set when a local mutation was applied in memory but could not be
  /// written to disk. The cart stays usable; the UI warns that it may not
  /// survive a restart.
  final String? persistenceError;

  /// The cart, or an empty one before the first read completes.
  Cart get cart => cartState.data ?? const Cart.empty();

  bool get isEmpty => cart.isEmpty;

  /// True while the persisted cart is being read — the only loading state
  /// the cart ever has.
  bool get isRestoring => cartState.isLoading;

  /// True when the persisted cart could not be read at all.
  bool get restoreFailed => cartState.hasError && !cartState.hasData;

  CartState copyWith({
    AsyncState<Cart>? cartState,
    CartFeedback? feedback,
    String? persistenceError,
    bool clearPersistenceError = false,
  }) {
    return CartState(
      cartState: cartState ?? this.cartState,
      feedback: feedback ?? this.feedback,
      persistenceError: clearPersistenceError
          ? null
          : (persistenceError ?? this.persistenceError),
    );
  }

  @override
  List<Object?> get props => [cartState, feedback, persistenceError];
}
