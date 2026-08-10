import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/widgets/status_view.dart';
import '../../../../di/injector.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/cubit/cart_state.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../cart/presentation/widgets/cart_feedback_listener.dart';
import '../../../dev_tools/presentation/server_scenario_sheet.dart';
import '../../../orders/presentation/screens/orders_screen.dart';
import '../cubit/products_cubit.dart';
import '../cubit/products_state.dart';
import '../widgets/product_card.dart';
import 'product_details_screen.dart';

class ProductsScreen extends StatelessWidget {
  const ProductsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => getIt<ProductsCubit>()..load(),
      child: const _ProductsView(),
    );
  }
}

class _ProductsView extends StatelessWidget {
  const _ProductsView();

  @override
  Widget build(BuildContext context) {
    return CartFeedbackListener(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Store'),
          actions: [
            IconButton(
              tooltip: 'Order history',
              onPressed: () => Navigator.of(context).push(OrdersScreen.route()),
              icon: const Icon(Icons.receipt_long_outlined),
            ),
            IconButton(
              tooltip: 'Mock server',
              onPressed: () => ServerScenarioSheet.show(context),
              icon: const Icon(Icons.dns_outlined),
            ),
            const CartBadgeButton(),
          ],
        ),
        body: BlocBuilder<ProductsCubit, ProductsState>(
          builder: (context, state) {
            return switch (state.status) {
              ProductsStatus.initial || ProductsStatus.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              ProductsStatus.failure => StatusView(
                icon: Icons.cloud_off_rounded,
                title: 'Could not load products',
                message: state.errorMessage,
                actionLabel: 'Retry',
                onAction: () => context.read<ProductsCubit>().load(),
              ),
              ProductsStatus.success when state.products.isEmpty =>
                const StatusView(
                  icon: Icons.inventory_2_outlined,
                  title: 'No products available',
                ),
              ProductsStatus.success => _ProductList(state: state),
            };
          },
        ),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({required this.state});

  final ProductsState state;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => context.read<ProductsCubit>().load(),
      child: BlocBuilder<CartCubit, CartState>(
        buildWhen: (prev, next) => prev.cart != next.cart,
        builder: (context, cartState) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            itemCount: state.products.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final product = state.products[index];
              return ProductCard(
                product: product,
                quantityInCart: cartState.cart.quantityOf(product.id),
                onTap: () => Navigator.of(
                  context,
                ).push(ProductDetailsScreen.route(product)),
                onAdd: () => context.read<CartCubit>().addProduct(product),
              );
            },
          );
        },
      ),
    );
  }
}
