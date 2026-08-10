import 'package:flutter/material.dart';

import '../../../../core/utils/money.dart';
import '../../domain/cart.dart';

/// Renders totals that the [Cart] aggregate computed. The widget performs no
/// arithmetic of its own — subtotal, shipping and total are all read from the
/// domain object, which is what keeps the displayed total and the amount sent
/// to the server identical by construction.
class CartSummary extends StatelessWidget {
  const CartSummary({super.key, required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        _Row(label: 'Subtotal', value: formatCents(cart.subtotalCents)),
        const SizedBox(height: 6),
        _Row(
          label: 'Shipping',
          value: cart.shippingCents == 0
              ? 'Free'
              : formatCents(cart.shippingCents),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Divider(height: 1),
        ),
        _Row(
          label: 'Total',
          value: formatCents(cart.totalCents),
          style: theme.textTheme.titleMedium,
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.style});

  final String label;
  final String value;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    final effective = style ?? Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: effective),
        Text(value, style: effective),
      ],
    );
  }
}
