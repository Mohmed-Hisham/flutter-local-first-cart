import 'package:flutter/material.dart';

import '../../../../core/utils/money.dart';
import '../../domain/cart_validation.dart';

/// Renders one line of the local-vs-server diff.
///
/// The widget only formats a [LineVerdict] — the classification itself was
/// made in the data layer, so the UI never re-derives "is this a price
/// change?" from raw numbers.
class VerdictTile extends StatelessWidget {
  const VerdictTile({super.key, required this.verdict});

  final LineVerdict verdict;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = _styleFor(theme.colorScheme, verdict.kind);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(style.icon, color: style.color),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(verdict.name, style: theme.textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    style.headline,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: style.color,
                    ),
                  ),
                  if (style.detail != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      style.detail!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  _VerdictStyle _styleFor(ColorScheme scheme, LineVerdictKind kind) {
    return switch (kind) {
      LineVerdictKind.valid => _VerdictStyle(
        icon: Icons.check_circle_outline_rounded,
        color: scheme.primary,
        headline: 'Valid',
        detail:
            '${verdict.requestedQuantity} × '
            '${formatCents(verdict.localUnitPriceCents)}',
      ),
      LineVerdictKind.quantityReduced => _VerdictStyle(
        icon: Icons.production_quantity_limits_rounded,
        color: scheme.tertiary,
        headline: 'Quantity changed',
        detail:
            'You requested ${verdict.requestedQuantity}, only '
            '${verdict.approvedQuantity} available',
      ),
      LineVerdictKind.priceChanged => _VerdictStyle(
        icon: Icons.price_change_outlined,
        color: scheme.tertiary,
        headline: 'Price changed',
        detail:
            'Was ${formatCents(verdict.localUnitPriceCents)}, now '
            '${formatCents(verdict.serverUnitPriceCents ?? 0)}',
      ),
      LineVerdictKind.unavailable => _VerdictStyle(
        icon: Icons.remove_shopping_cart_outlined,
        color: scheme.error,
        headline: 'No longer available',
        detail: 'This item will be removed from your cart',
      ),
      LineVerdictKind.notFound => _VerdictStyle(
        icon: Icons.help_outline_rounded,
        color: scheme.error,
        headline: 'No longer sold',
        detail: 'This item will be removed from your cart',
      ),
    };
  }
}

class _VerdictStyle {
  const _VerdictStyle({
    required this.icon,
    required this.color,
    required this.headline,
    this.detail,
  });

  final IconData icon;
  final Color color;
  final String headline;
  final String? detail;
}
