import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/status_view.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';
import '../widgets/cart_feedback_listener.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/cart_summary.dart';
import 'checkout_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const CartScreen());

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
            return switch (state.status) {
              CartStatus.initial || CartStatus.restoring => const Center(
                child: CircularProgressIndicator(),
              ),
              CartStatus.restoreFailed => StatusView(
                icon: Icons.sd_card_alert_outlined,
                title: 'Your saved cart could not be opened',
                message: state.persistenceError,
                actionLabel: 'Try again',
                onAction: () => context.read<CartCubit>().restore(),
              ),
              CartStatus.ready when state.isEmpty => const StatusView(
                icon: Icons.shopping_cart_outlined,
                title: 'Your cart is empty',
                message: 'Items you add are saved on this device.',
              ),
              CartStatus.ready => _CartBody(state: state),
            };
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
  const _CartBody({required this.state});

  final CartState state;

  @override
  Widget build(BuildContext context) {
    final cart = state.cart;
    final cubit = context.read<CartCubit>();

    return Column(
      children: [
        if (state.persistenceError != null)
          _PersistenceWarning(message: state.persistenceError!),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            itemCount: cart.items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = cart.items[index];
              return CartItemTile(
                item: item,
                onIncrement: () => cubit.increment(item.productId),
                onDecrement: () => cubit.decrement(item.productId),
                onRemove: () => cubit.remove(item.productId),
              );
            },
          ),
        ),
        _CheckoutBar(state: state),
      ],
    );
  }
}

class _PersistenceWarning extends StatelessWidget {
  const _PersistenceWarning({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      color: scheme.errorContainer,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: scheme.onErrorContainer),
          const SizedBox(width: 10),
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
  const _CheckoutBar({required this.state});

  final CartState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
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
              CartSummary(cart: state.cart),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () =>
                    Navigator.of(context).push(CheckoutScreen.route()),
                icon: const Icon(Icons.verified_outlined),
                label: const Text('Validate & checkout'),
              ),
              const SizedBox(height: 6),
              Text(
                'Everything above is local. The server is contacted only when '
                'you continue.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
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
