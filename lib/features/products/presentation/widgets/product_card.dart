import 'package:flutter/material.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/product_thumbnail.dart';
import '../../domain/product.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    required this.quantityInCart,
    required this.onTap,
    required this.onAdd,
  });

  final Product product;
  final int quantityInCart;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ProductThumbnail(icon: product.icon),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      style: theme.textTheme.titleSmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      formatCents(product.unitPriceCents),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _StockLabel(product: product),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _AddButton(
                enabled: product.canBeAdded,
                quantityInCart: quantityInCart,
                onAdd: onAdd,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StockLabel extends StatelessWidget {
  const _StockLabel({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (!product.canBeAdded) {
      return Text(
        'Out of stock',
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      );
    }
    final low = product.stock <= 3;
    return Text(
      low ? 'Only ${product.stock} left' : '${product.stock} in stock',
      style: theme.textTheme.labelMedium?.copyWith(
        color: low
            ? theme.colorScheme.tertiary
            : theme.colorScheme.onSurfaceVariant,
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({
    required this.enabled,
    required this.quantityInCart,
    required this.onAdd,
  });

  final bool enabled;
  final int quantityInCart;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          onPressed: enabled ? onAdd : null,
          icon: const Icon(Icons.add_shopping_cart_rounded),
          tooltip: 'Add to cart',
        ),
        if (quantityInCart > 0)
          Text(
            'In cart: $quantityInCart',
            style: Theme.of(context).textTheme.labelSmall,
          ),
      ],
    );
  }
}
