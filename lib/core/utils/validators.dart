import '../../features/cart/domain/cart.dart';

/// Input validation rules, kept in one place so the same rule is enforced
/// wherever the input appears and so each rule can be unit-tested without a
/// widget.
///
/// Each validator returns `null` when the value is acceptable and an error
/// message otherwise — the signature Flutter's `FormField.validator` expects.
///
/// These rules **restate** domain limits for the sake of a good error
/// message; they never invent new ones. The per-line ceiling is read from
/// [Cart.maxQuantityPerLine] rather than copied, so the field and the
/// aggregate can never disagree.
abstract final class Validators {
  /// Validates a hand-typed cart quantity.
  ///
  /// [knownStock] is the availability the client last heard about, so the
  /// field can reject an impossible number before it reaches the cart. This
  /// is a convenience, not a guarantee: stock may have changed on the server
  /// since, which is exactly what checkout validation exists to catch.
  static String? quantity(String? value, {required int knownStock}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return 'Enter a quantity.';

    final parsed = int.tryParse(text);
    if (parsed == null) return 'Use digits only.';
    if (parsed < 1) return 'Quantity must be at least 1.';
    if (parsed > Cart.maxQuantityPerLine) {
      return 'Maximum ${Cart.maxQuantityPerLine} per item.';
    }
    if (parsed > knownStock) {
      return knownStock == 0
          ? 'This item is out of stock.'
          : 'Only $knownStock in stock.';
    }
    return null;
  }
}
