import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/status_view.dart';
import '../../../../di/injector.dart';
import '../../../orders/presentation/cubit/orders_cubit.dart';
import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';
import '../cubit/cart_validation_cubit.dart';
import '../cubit/cart_validation_state.dart';
import '../widgets/cart_summary.dart';
import '../widgets/verdict_tile.dart';

/// Where local state meets server truth.
///
/// The screen never edits the cart itself: it shows the verdicts and
/// dispatches the user's decision to [CartCubit], which owns the change.
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const CheckoutScreen());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          getIt<CartValidationCubit>()
            ..validate(context.read<CartCubit>().state.cart),
      child: const _CheckoutView(),
    );
  }
}

class _CheckoutView extends StatelessWidget {
  const _CheckoutView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: BlocConsumer<CartValidationCubit, CartValidationState>(
        listenWhen: (prev, next) =>
            prev.status != next.status &&
            next.status == ValidationStatus.ordered,
        listener: (context, state) {
          // Order accepted: record it locally and empty the cart. Both are
          // local writes; the server has already committed.
          final cartCubit = context.read<CartCubit>();
          context.read<OrdersCubit>().recordPlacedOrder(
            orderId: state.orderId!,
            cart: cartCubit.state.cart,
          );
          cartCubit.onOrderPlaced();
        },
        builder: (context, state) {
          return switch (state.status) {
            ValidationStatus.idle ||
            ValidationStatus.inProgress => const _ValidatingView(),
            ValidationStatus.failed => _FailedView(state: state),
            ValidationStatus.approved => _ApprovedView(state: state),
            ValidationStatus.conflicted => _ConflictView(state: state),
            ValidationStatus.ordered => _OrderedView(state: state),
          };
        },
      ),
    );
  }
}

class _ValidatingView extends StatelessWidget {
  const _ValidatingView();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 20),
          Text(
            'Checking your cart against the server…',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

/// A failed round-trip is explicitly non-destructive: the message says so,
/// and the only actions are retry or go back to the (intact) cart.
class _FailedView extends StatelessWidget {
  const _FailedView({required this.state});

  final CartValidationState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StatusView(
            icon: Icons.wifi_off_rounded,
            title: 'Validation failed',
            message:
                '${state.errorMessage ?? 'Something went wrong.'}\n\n'
                'Nothing was changed or lost — your cart is still saved on '
                'this device.',
          ),
        ),
        _ActionBar(
          children: [
            FilledButton(
              onPressed: () => context.read<CartValidationCubit>().validate(
                context.read<CartCubit>().state.cart,
              ),
              child: const Text('Retry validation'),
            ),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to cart'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ApprovedView extends StatelessWidget {
  const _ApprovedView({required this.state});

  final CartValidationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final verdicts = state.validation?.verdicts ?? const [];

    return BlocBuilder<CartCubit, CartState>(
      builder: (context, cartState) {
        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  _Banner(
                    icon: Icons.verified_rounded,
                    color: theme.colorScheme.primary,
                    title: 'Your cart is up to date',
                    message:
                        'Prices, stock and availability all match the server.',
                  ),
                  const SizedBox(height: 16),
                  for (final verdict in verdicts) ...[
                    VerdictTile(verdict: verdict),
                    const SizedBox(height: 8),
                  ],
                  const SizedBox(height: 8),
                  CartSummary(cart: cartState.cart),
                ],
              ),
            ),
            _ActionBar(
              children: [
                FilledButton(
                  onPressed: state.isBusy
                      ? null
                      : () => context.read<CartValidationCubit>().placeOrder(
                          cartState.cart,
                        ),
                  child: const Text('Place order'),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

/// The reconciliation screen.
///
/// It shows the diff and offers actions, but applies nothing on its own —
/// every button delegates to a domain operation via [CartCubit].
class _ConflictView extends StatelessWidget {
  const _ConflictView({required this.state});

  final CartValidationState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final validation = state.validation!;

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            children: [
              _Banner(
                icon: Icons.sync_problem_rounded,
                color: theme.colorScheme.tertiary,
                title: 'The server sees things differently',
                message:
                    'Nothing has been changed yet. Review the differences and '
                    'choose what to do.',
              ),
              const SizedBox(height: 16),
              for (final verdict in validation.verdicts) ...[
                VerdictTile(verdict: verdict),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
        _ActionBar(
          children: [
            FilledButton(
              onPressed: () async {
                await context.read<CartCubit>().applyValidation(validation);
                if (!context.mounted) return;
                await context.read<CartValidationCubit>().validate(
                  context.read<CartCubit>().state.cart,
                );
              },
              child: const Text('Apply changes'),
            ),
            if (validation.hasDroppedItems)
              OutlinedButton(
                onPressed: () async {
                  await context.read<CartCubit>().removeUnavailable(validation);
                  if (!context.mounted) return;
                  await context.read<CartValidationCubit>().validate(
                    context.read<CartCubit>().state.cart,
                  );
                },
                child: const Text('Remove unavailable items only'),
              ),
            OutlinedButton(
              onPressed: () => context.read<CartValidationCubit>().validate(
                context.read<CartCubit>().state.cart,
              ),
              child: const Text('Retry validation'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Back to cart'),
            ),
          ],
        ),
      ],
    );
  }
}

class _OrderedView extends StatelessWidget {
  const _OrderedView({required this.state});

  final CartValidationState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: StatusView(
            icon: Icons.check_circle_rounded,
            title: 'Order placed',
            message: 'Order ${state.orderId} is now in your history.',
          ),
        ),
        _ActionBar(
          children: [
            FilledButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Back to store'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.icon,
    required this.color,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                const SizedBox(height: 4),
                Text(message, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  const _ActionBar({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(top: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < children.length; i++) ...[
                if (i > 0) const SizedBox(height: 8),
                children[i],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
