import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/money.dart';
import '../../../../core/widgets/product_thumbnail.dart';
import '../../../../core/widgets/status_view.dart';
import '../../../../di/injector.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/screens/cart_screen.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../cart/presentation/widgets/cart_feedback_listener.dart';
import '../../../products/presentation/cubit/products_cubit.dart';
import '../../../products/presentation/cubit/products_state.dart';
import '../../domain/order.dart';
import '../../domain/reorder_planner.dart';
import '../cubit/orders_cubit.dart';
import '../cubit/orders_state.dart';

class OrdersScreen extends StatelessWidget {
  const OrdersScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const OrdersScreen());

  @override
  Widget build(BuildContext context) {
    // The catalog is loaded here so reorder can be planned against current
    // product data without a request at the moment the user taps Reorder.
    return BlocProvider(
      create: (_) => getIt<ProductsCubit>()..load(),
      child: const _OrdersView(),
    );
  }
}

class _OrdersView extends StatelessWidget {
  const _OrdersView();

  @override
  Widget build(BuildContext context) {
    return CartFeedbackListener(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Order history'),
          actions: const [CartBadgeButton()],
        ),
        body: BlocBuilder<OrdersCubit, OrdersState>(
          builder: (context, state) {
            return switch (state.status) {
              OrdersStatus.initial || OrdersStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              OrdersStatus.failure => StatusView(
                icon: Icons.sd_card_alert_outlined,
                title: 'Could not read your order history',
                message: state.errorMessage,
                actionLabel: 'Retry',
                onAction: () => context.read<OrdersCubit>().load(),
              ),
              OrdersStatus.success when state.orders.isEmpty =>
                const StatusView(
                  icon: Icons.receipt_long_outlined,
                  title: 'No orders yet',
                  message:
                      'Place an order and it will appear here, ready to '
                      'reorder into your local cart.',
                ),
              OrdersStatus.success => ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                itemCount: state.orders.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) =>
                    _OrderCard(order: state.orders[index]),
              ),
            };
          },
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final Order order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(order.id, style: theme.textTheme.titleSmall),
                ),
                Text(
                  formatCents(order.totalCents),
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              '${_formatDate(order.placedAt)} · ${order.itemCount} item'
              '${order.itemCount == 1 ? '' : 's'}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            for (final line in order.lines)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    ProductThumbnail(icon: line.icon, size: 36),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${line.quantity} × ${line.name}',
                        style: theme.textTheme.bodyMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Text(
                      formatCents(line.lineTotalCents),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              onPressed: () => _reorder(context),
              icon: const Icon(Icons.replay_rounded),
              label: const Text('Reorder into cart'),
            ),
          ],
        ),
      ),
    );
  }

  /// Reorder is a purely local operation.
  ///
  /// The plan is computed by the domain from the catalog already in memory,
  /// applied to the local cart, and only then does the user get the option to
  /// validate against the server. No network call happens on this tap.
  Future<void> _reorder(BuildContext context) async {
    final catalog = context.read<ProductsCubit>().state;
    final cartCubit = context.read<CartCubit>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    if (catalog.status != ProductsStatus.success) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Product data is still loading. Try again in a moment.',
          ),
        ),
      );
      return;
    }

    final plan = ReorderPlanner.plan(order: order, catalog: catalog.products);
    if (plan.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text('None of these items can be ordered right now.'),
        ),
      );
      return;
    }

    await cartCubit.addProducts(plan.additions);
    if (!context.mounted) return;

    if (plan.skipped.isNotEmpty) {
      await _showSkippedSheet(context, plan);
      if (!context.mounted) return;
    }
    navigator.push(CartScreen.route());
  }

  Future<void> _showSkippedSheet(BuildContext context, ReorderPlan plan) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) {
        final theme = Theme.of(sheetContext);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Some items were not added',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  '${plan.additions.length} item'
                  '${plan.additions.length == 1 ? ' was' : 's were'} added to '
                  'your cart.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 14),
                for (final skipped in plan.skipped)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.remove_shopping_cart_outlined,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(skipped.line.name),
                    subtitle: Text(switch (skipped.reason) {
                      ReorderSkipReason.noLongerSold =>
                        'No longer sold in the store',
                      ReorderSkipReason.outOfStock => 'Currently out of stock',
                    }),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: const Text('Continue to cart'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    final local = date.toLocal();
    final month = local.month.toString().padLeft(2, '0');
    final day = local.day.toString().padLeft(2, '0');
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '${local.year}-$month-$day $hour:$minute';
  }
}
