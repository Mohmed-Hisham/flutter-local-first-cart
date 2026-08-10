import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';

/// Turns the cart's one-shot [CartFeedback] into snackbars.
///
/// Wrapping a screen in this listener is what gives "added to cart" its
/// instant confirmation: the message is emitted in the same synchronous
/// state change as the cart mutation, before anything is written to disk.
class CartFeedbackListener extends StatelessWidget {
  const CartFeedbackListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return BlocListener<CartCubit, CartState>(
      listenWhen: (prev, next) =>
          next.feedback != null && prev.feedback != next.feedback,
      listener: (context, state) {
        final feedback = state.feedback!;
        final scheme = Theme.of(context).colorScheme;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(feedback.message),
              backgroundColor: feedback.isError ? scheme.error : null,
            ),
          );
      },
      child: child,
    );
  }
}
