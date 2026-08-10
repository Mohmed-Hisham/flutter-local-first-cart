import 'cart.dart';
import 'cart_item.dart';
import 'cart_validation.dart';

/// Applies a [CartValidation] to a local [Cart].
///
/// Reconciliation is a deliberate, explicit step rather than a side effect of
/// validation, and it lives here — in the domain — so that:
///
/// * The client never silently overwrites the user's cart with server state.
///   Validation only *reports*; the user decides whether to apply.
/// * The exact same pure function is used by the UI action and by tests.
///
/// The rules:
/// * Unavailable / unknown products are removed.
/// * Reduced quantities are lowered to what the server will fulfil.
/// * Changed prices are adopted (the server is authoritative on price).
/// * Lines with no verdict are left untouched — a partial verdict list must
///   never silently drop items the server did not talk about.
abstract final class CartReconciler {
  static Cart apply(Cart cart, CartValidation validation) {
    final byId = {for (final v in validation.verdicts) v.productId: v};

    final reconciled = <CartItem>[];
    for (final item in cart.items) {
      final verdict = byId[item.productId];
      if (verdict == null) {
        reconciled.add(item);
        continue;
      }
      if (verdict.isDropped || verdict.approvedQuantity <= 0) continue;

      reconciled.add(
        item.copyWith(
          quantity: verdict.approvedQuantity,
          unitPriceCents: verdict.serverUnitPriceCents ?? item.unitPriceCents,
          knownStock: verdict.approvedQuantity,
        ),
      );
    }
    return Cart(reconciled);
  }

  /// A narrower action for the "Remove unavailable items" button: drops only
  /// the lines the server cannot fulfil at all, leaving price and quantity
  /// conflicts for the user to decide on separately.
  static Cart removeUnavailable(Cart cart, CartValidation validation) {
    final dropped = {
      for (final v in validation.verdicts)
        if (v.isDropped) v.productId,
    };
    if (dropped.isEmpty) return cart;
    return Cart(
      cart.items.where((i) => !dropped.contains(i.productId)).toList(),
    );
  }
}
