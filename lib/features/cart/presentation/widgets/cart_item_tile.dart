import 'package:flutter/material.dart';

import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/widgets/product_thumbnail.dart';
import '../../domain/cart_item.dart';

class CartItemTile extends StatelessWidget {
  const CartItemTile({
    super.key,
    required this.item,
    required this.onIncrement,
    required this.onDecrement,
    required this.onRemove,
    required this.onEditQuantity,
  });

  final CartItem item;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onRemove;

  /// Tapping the quantity opens a field for typing an exact amount.
  final VoidCallback onEditQuantity;

  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final atStockCeiling = item.quantity >= item.knownStock;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ProductThumbnail(
              icon: item.icon,
              size: AppConstants.thumbnailMedium,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.name,
                          style: theme.textTheme.titleSmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      IconButton(
                        onPressed: onRemove,
                        visualDensity: VisualDensity.compact,
                        tooltip: 'Remove',
                        icon: const Icon(Icons.close_rounded, size: 20),
                      ),
                    ],
                  ),
                  Text(
                    '${formatCents(item.unitPriceCents)} each',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _QuantityStepper(
                        quantity: item.quantity,
                        canIncrement: !atStockCeiling,
                        onIncrement: onIncrement,
                        onDecrement: onDecrement,
                        onEditQuantity: onEditQuantity,
                      ),
                      Text(
                        formatCents(item.lineTotalCents),
                        style: theme.textTheme.titleSmall,
                      ),
                    ],
                  ),
                  if (atStockCeiling)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        'Maximum known stock reached',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.tertiary,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({
    required this.quantity,
    required this.canIncrement,
    required this.onIncrement,
    required this.onDecrement,
    required this.onEditQuantity,
  });

  final int quantity;
  final bool canIncrement;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onEditQuantity;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _StepperButton(
            icon: quantity == 1
                ? Icons.delete_outline_rounded
                : Icons.remove_rounded,
            onPressed: onDecrement,
            semanticLabel: quantity == 1 ? 'Remove item' : 'Decrease quantity',
          ),
          Tooltip(
            message: 'Set quantity',
            child: InkWell(
              onTap: onEditQuantity,
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 40,
                height: 40,
                child: Center(
                  child: Text('$quantity', style: context.textTheme.titleSmall),
                ),
              ),
            ),
          ),
          _StepperButton(
            icon: Icons.add_rounded,
            onPressed: canIncrement ? onIncrement : null,
            semanticLabel: 'Increase quantity',
          ),
        ],
      ),
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
  });

  final IconData icon;
  final VoidCallback? onPressed;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onPressed,
      visualDensity: VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      tooltip: semanticLabel,
      icon: Icon(icon, size: 18),
    );
  }
}
