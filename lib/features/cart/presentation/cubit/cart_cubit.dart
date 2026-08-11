import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/state/async_state.dart';
import '../../../products/domain/product.dart';
import '../../domain/cart.dart';
import '../../domain/cart_repository.dart';
import '../../domain/product_quantity.dart';
import '../../domain/cart_validation.dart';
import '../../domain/reconciler.dart';
import 'cart_state.dart';

/// Owns the local cart.
///
/// The local-first contract this cubit enforces:
///
/// 1. Every mutation is computed **synchronously** by the [Cart] aggregate
///    and emitted immediately — the UI never waits on I/O.
/// 2. The new cart is persisted afterwards, as a write-behind.
/// 3. A failed write does **not** roll back the emitted state. The user keeps
///    working; they are told the cart may not survive a restart.
///
/// This cubit performs no network calls at all. Server interaction lives in
/// [CartValidationCubit]; the only way server truth enters the cart is
/// [applyValidation]/[removeUnavailable], which the user triggers explicitly.
class CartCubit extends Cubit<CartState> {
  CartCubit(this._repository) : super(const CartState());

  final CartRepository _repository;

  int _feedbackNonce = 0;

  /// Reads the persisted cart at startup. This is the only place the cart
  /// shows a loading state.
  Future<void> restore() async {
    emit(state.copyWith(cartState: state.cartState.toLoading()));
    final result = await _repository.load();
    result.when(
      success: (cart) =>
          emit(state.copyWith(cartState: state.cartState.toSuccess(cart))),
      // A read failure leaves the slice with an error and no data, so the
      // screen offers recovery instead of pretending the cart is empty.
      failure: (failure) => emit(
        CartState(
          cartState: AsyncState<Cart>.failure(failure.message),
          persistenceError: failure.message,
        ),
      ),
    );
  }

  Future<void> addProduct(Product product, {int quantity = 1}) {
    if (!product.canBeAdded) {
      return _emitFeedback('${product.name} is out of stock.', isError: true);
    }
    final before = state.cart.quantityOf(product.id);
    final updated = state.cart.addProduct(product, quantity: quantity);
    final added = updated.quantityOf(product.id) - before;

    if (added <= 0) {
      return _emitFeedback(
        'You already have the maximum available quantity of '
        '${product.name} in your cart.',
        isError: true,
      );
    }
    return _commit(
      updated,
      feedback: added < quantity
          ? 'Only $added more of ${product.name} could be added.'
          : '${product.name} added to your cart.',
    );
  }

  Future<void> increment(String productId) =>
      _commit(state.cart.increment(productId));

  Future<void> decrement(String productId) =>
      _commit(state.cart.decrement(productId));

  Future<void> setQuantity(String productId, int quantity) =>
      _commit(state.cart.setQuantity(productId, quantity));

  Future<void> remove(String productId) {
    final item = state.cart.findItem(productId);
    if (item == null) return Future<void>.value();
    return _commit(
      state.cart.removeProduct(productId),
      feedback: '${item.name} removed from your cart.',
    );
  }

  Future<void> clear() async {
    if (state.cart.isEmpty) return;
    emit(
      state.copyWith(
        cartState: state.cartState.toSuccess(const Cart.empty()),
        feedback: _feedback('Cart cleared.'),
      ),
    );
    final result = await _repository.clear();
    result.when(success: (_) {}, failure: _reportPersistenceFailure);
  }

  /// Adds a batch of products in one shot — used by reorder, so a previous
  /// order becomes local cart state with no network call and a single
  /// persistence write.
  ///
  /// Returns the number of lines that actually changed the cart; the caller
  /// reports on the ones the cart's rules refused.
  Future<int> addProducts(List<ProductQuantity> additions) async {
    var cart = state.cart;
    var applied = 0;
    for (final addition in additions) {
      final before = cart.quantityOf(addition.product.id);
      cart = cart.addProduct(addition.product, quantity: addition.quantity);
      if (cart.quantityOf(addition.product.id) > before) applied++;
    }
    if (applied > 0) await _commit(cart);
    return applied;
  }

  /// Applies server truth to the local cart. Called only when the user
  /// chooses "Apply changes" on the validation screen.
  Future<void> applyValidation(CartValidation validation) => _commit(
    CartReconciler.apply(state.cart, validation),
    feedback: 'Cart updated to match availability.',
  );

  /// Drops only the lines the server cannot fulfil at all.
  Future<void> removeUnavailable(CartValidation validation) => _commit(
    CartReconciler.removeUnavailable(state.cart, validation),
    feedback: 'Unavailable items removed.',
  );

  /// Empties the cart after an order has been accepted by the server.
  Future<void> onOrderPlaced() async {
    emit(
      state.copyWith(
        cartState: state.cartState.toSuccess(const Cart.empty()),
        clearPersistenceError: true,
      ),
    );
    final result = await _repository.clear();
    result.when(success: (_) {}, failure: _reportPersistenceFailure);
  }

  /// Emit first, persist second. The emitted state is never rolled back on a
  /// storage failure — see the class doc.
  ///
  /// `toSuccess` rather than `withData`: after a local mutation the in-memory
  /// cart *is* the truth, so the slice settles as valid and any earlier
  /// restore error stops being relevant. That is what lets a user whose cart
  /// could not be read simply start a new one.
  Future<void> _commit(Cart cart, {String? feedback}) async {
    if (cart == state.cart && feedback == null) return;
    emit(
      state.copyWith(
        cartState: state.cartState.toSuccess(cart),
        feedback: feedback == null ? null : _feedback(feedback),
        clearPersistenceError: true,
      ),
    );
    final result = await _repository.save(cart);
    result.when(success: (_) {}, failure: _reportPersistenceFailure);
  }

  void _reportPersistenceFailure(Failure failure) {
    emit(state.copyWith(persistenceError: failure.message));
  }

  Future<void> _emitFeedback(String message, {bool isError = false}) async {
    emit(state.copyWith(feedback: _feedback(message, isError: isError)));
  }

  CartFeedback _feedback(String message, {bool isError = false}) =>
      CartFeedback(message: message, nonce: ++_feedbackNonce, isError: isError);
}
