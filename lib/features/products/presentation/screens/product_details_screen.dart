import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/product_thumbnail.dart';
import '../../../cart/domain/cart.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/cubit/cart_state.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../cart/presentation/widgets/cart_feedback_listener.dart';
import '../../domain/product.dart';

class ProductDetailsScreen extends StatefulWidget {
  const ProductDetailsScreen({super.key, required this.product});

  static Route<void> route(Product product) =>
      MaterialPageRoute(builder: (_) => ProductDetailsScreen(product: product));

  final Product product;

  @override
  State<ProductDetailsScreen> createState() => _ProductDetailsScreenState();
}

class _ProductDetailsScreenState extends State<ProductDetailsScreen> {
  int _quantity = 1;

  /// The picker is bounded by known stock and by the cart's own per-line
  /// ceiling, so the screen cannot offer a quantity the cart would refuse.
  int get _maxSelectable {
    final byStock = widget.product.stock;
    return byStock < Cart.maxQuantityPerLine
        ? byStock
        : Cart.maxQuantityPerLine;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final product = widget.product;

    return CartFeedbackListener(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Product'),
          actions: const [CartBadgeButton()],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Center(child: ProductThumbnail(icon: product.icon, size: 140)),
            const SizedBox(height: 24),
            Text(product.name, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 8),
            Text(
              formatCents(product.unitPriceCents),
              style: theme.textTheme.titleLarge?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            _AvailabilityChip(product: product),
            const SizedBox(height: 20),
            Text(product.description, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 28),
            if (product.canBeAdded)
              _QuantitySelector(
                quantity: _quantity,
                max: _maxSelectable,
                onChanged: (value) => setState(() => _quantity = value),
              ),
            const SizedBox(height: 20),
            BlocBuilder<CartCubit, CartState>(
              buildWhen: (prev, next) =>
                  prev.cart.quantityOf(product.id) !=
                  next.cart.quantityOf(product.id),
              builder: (context, state) {
                final inCart = state.cart.quantityOf(product.id);
                return Column(
                  children: [
                    FilledButton.icon(
                      onPressed: product.canBeAdded
                          ? () => context.read<CartCubit>().addProduct(
                              product,
                              quantity: _quantity,
                            )
                          : null,
                      icon: const Icon(Icons.add_shopping_cart_rounded),
                      label: Text(
                        product.canBeAdded
                            ? 'Add to cart'
                            : 'Currently unavailable',
                      ),
                    ),
                    if (inCart > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        '$inCart already in your cart',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailabilityChip extends StatelessWidget {
  const _AvailabilityChip({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final available = product.canBeAdded;
    return Align(
      alignment: Alignment.centerLeft,
      child: Chip(
        avatar: Icon(
          available ? Icons.check_circle_outline : Icons.remove_shopping_cart,
          size: 18,
          color: available ? scheme.primary : scheme.error,
        ),
        label: Text(available ? '${product.stock} in stock' : 'Out of stock'),
      ),
    );
  }
}

class _QuantitySelector extends StatelessWidget {
  const _QuantitySelector({
    required this.quantity,
    required this.max,
    required this.onChanged,
  });

  final int quantity;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text('Quantity', style: theme.textTheme.titleSmall),
        Row(
          children: [
            IconButton.outlined(
              onPressed: quantity > 1 ? () => onChanged(quantity - 1) : null,
              icon: const Icon(Icons.remove),
            ),
            SizedBox(
              width: 48,
              child: Text(
                '$quantity',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ),
            IconButton.outlined(
              onPressed: quantity < max ? () => onChanged(quantity + 1) : null,
              icon: const Icon(Icons.add),
            ),
          ],
        ),
      ],
    );
  }
}
