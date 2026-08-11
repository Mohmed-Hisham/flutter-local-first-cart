import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routes/app_router.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../core/utils/extensions.dart';
import '../../../../core/widgets/generic_state_builder.dart';
import '../../../../core/widgets/status_view.dart';
import '../../domain/cart.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';
import '../widgets/cart_feedback_listener.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/cart_summary.dart';
import '../widgets/set_quantity_dialog.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CartFeedbackListener(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Your cart'),
          actions: [
            BlocBuilder<CartCubit, CartState>(
              buildWhen: (prev, next) => prev.isEmpty != next.isEmpty,
              builder: (context, state) {
                if (state.isEmpty) return const SizedBox.shrink();
                return TextButton(
                  onPressed: () => _confirmClear(context),
                  child: const Text('Clear'),
                );
              },
            ),
          ],
        ),
        body: BlocBuilder<CartCubit, CartState>(
          builder: (context, state) {
            return GenericStateBuilder<Cart>(
              state: state.cartState,
              onRetry: () => context.read<CartCubit>().restore(),
              errorIcon: Icons.sd_card_alert_outlined,
              errorTitle: 'Your saved cart could not be opened',
              retryLabel: 'Try again',
              isEmpty: (cart) => cart.isEmpty,
              emptyBuilder: (_) => const StatusView(
                icon: Icons.shopping_cart_outlined,
                title: 'Your cart is empty',
                message: 'Items you add are saved on this device.',
              ),
              builder: (context, cart) => _CartBody(
                cart: cart,
                persistenceError: state.persistenceError,
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final cubit = context.read<CartCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text('This removes every item from your cart.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.clear();
  }
}

class _CartBody extends StatelessWidget {
  const _CartBody({required this.cart, this.persistenceError});

  final Cart cart;
  final String? persistenceError;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CartCubit>();

    return Column(
      children: [
        if (persistenceError != null)
          _PersistenceWarning(message: persistenceError!),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              AppConstants.spacingMd,
              AppConstants.spacingLg,
              AppConstants.spacingLg,
            ),
            itemCount: cart.items.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppConstants.spacingSm + 2),
            itemBuilder: (context, index) {
              final item = cart.items[index];
              return CartItemTile(
                item: item,
                onIncrement: () => cubit.increment(item.productId),
                onDecrement: () => cubit.decrement(item.productId),
                onRemove: () => cubit.remove(item.productId),
                onEditQuantity: () =>
                    showSetQuantityDialog(context, item: item),
              );
            },
          ),
        ),
        _CheckoutBar(cart: cart),
      ],
    );
  }
}

class _PersistenceWarning extends StatelessWidget {
  const _PersistenceWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.spacingLg,
        vertical: AppConstants.spacingSm + 2,
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: AppConstants.spacingSm + 2),
          Expanded(
            child: Text(
              '$message Your cart still works, but it may not survive a '
              'restart.',
              style: TextStyle(color: scheme.onErrorContainer, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.cart});

  final Cart cart;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CartSummary(cart: cart),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () => AppRouter.openCheckout(context),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Validate & checkout'),
              ),
              const SizedBox(height: AppConstants.spacingSm - 2),
              Text(
                'Everything above is local. The server is contacted only when '
                'you continue.',
                textAlign: TextAlign.center,
                style: context.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
