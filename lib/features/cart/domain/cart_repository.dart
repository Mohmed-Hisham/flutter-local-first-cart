import '../../../core/result/result.dart';
import 'cart.dart';
import 'cart_validation.dart';

/// Hides both sides of the cart's infrastructure from the presentation layer:
/// local persistence on one side, the server on the other.
///
/// Note the asymmetry, which is the whole point of the project:
/// [load]/[save]/[clear] are local and fast; [validate] and [placeOrder] are
/// the only methods that talk to a server.
abstract interface class CartRepository {
  /// Reads the persisted cart. Returns an empty cart when nothing is stored.
  Future<Result<Cart>> load();

  /// Persists the cart as the new local truth.
  Future<Result<void>> save(Cart cart);

  Future<Result<void>> clear();

  /// Asks the server to check the cart against current stock and prices.
  /// Never mutates local state — the caller decides what to do with the
  /// verdicts.
  Future<Result<CartValidation>> validate(Cart cart);

  /// Attempts to place the order. Returns the new order id on success, or a
  /// fresh [CartValidation] when the server rejected the cart because stock
  /// or prices moved between validation and submission.
  Future<Result<OrderPlacement>> placeOrder(Cart cart);
}

/// Either an accepted order, or a rejection carrying the reason.
sealed class OrderPlacement {
  const OrderPlacement();
}

class OrderAccepted extends OrderPlacement {
  const OrderAccepted(this.orderId);

  final String orderId;
}

class OrderRejected extends OrderPlacement {
  const OrderRejected(this.validation);

  final CartValidation validation;
}
