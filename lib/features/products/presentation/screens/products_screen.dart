import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/service_locator.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/utils/app_constants.dart';
import '../../../../core/widgets/generic_state_builder.dart';
import '../../../../core/widgets/status_view.dart';
import '../../../cart/presentation/cubit/cart_cubit.dart';
import '../../../cart/presentation/cubit/cart_state.dart';
import '../../../cart/presentation/widgets/cart_badge_button.dart';
import '../../../cart/presentation/widgets/cart_feedback_listener.dart';
import '../../../dev_tools/presentation/server_scenario_sheet.dart';
import '../../domain/product.dart';
import '../cubit/products_cubit.dart';
import '../cubit/products_state.dart';
import '../widgets/product_card.dart';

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
              onPressed: () => AppRouter.openOrders(context),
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
            return GenericStateBuilder<List<Product>>(
              state: state.productsState,
              onRetry: () => context.read<ProductsCubit>().load(),
              errorIcon: Icons.cloud_off_rounded,
              errorTitle: 'Could not load products',
              isEmpty: (products) => products.isEmpty,
              emptyBuilder: (_) => const StatusView(
                icon: Icons.inventory_2_outlined,
                title: 'No products available',
              ),
              builder: (context, products) => _ProductList(products: products),
            );
          },
        ),
      ),
    );
  }
}

class _ProductList extends StatelessWidget {
  const _ProductList({required this.products});

  final List<Product> products;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => context.read<ProductsCubit>().load(),
      child: BlocBuilder<CartCubit, CartState>(
        buildWhen: (prev, next) => prev.cart != next.cart,
        builder: (context, cartState) {
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spacingLg,
              AppConstants.spacingSm,
              AppConstants.spacingLg,
              AppConstants.spacingXl,
            ),
            itemCount: products.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppConstants.spacingSm + 2),
            itemBuilder: (context, index) {
              final product = products[index];
              return ProductCard(
                product: product,
                quantityInCart: cartState.cart.quantityOf(product.id),
                onTap: () => AppRouter.openProductDetails(context, product),
                onAdd: () => context.read<CartCubit>().addProduct(product),
              );
            },
          );
        },
      ),
    );
  }
}
