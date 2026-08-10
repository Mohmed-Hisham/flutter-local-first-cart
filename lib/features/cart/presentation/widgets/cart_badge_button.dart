import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubit/cart_cubit.dart';
import '../cubit/cart_state.dart';
import '../screens/cart_screen.dart';

/// App-bar cart button. Rebuilds only on quantity changes — the visible proof
/// that a local cart mutation reaches the UI on the same frame, with no
/// request in between.
class CartBadgeButton extends StatelessWidget {
  const CartBadgeButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      buildWhen: (prev, next) =>
          prev.cart.totalQuantity != next.cart.totalQuantity,
      builder: (context, state) {
        final count = state.cart.totalQuantity;
        return IconButton(
          tooltip: 'Cart',
          onPressed: () => Navigator.of(context).push(CartScreen.route()),
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            child: const Icon(Icons.shopping_cart_outlined),
          ),
        );
      },
    );
  }
}
