import 'package:flutter/material.dart';

import '../../features/cart/presentation/screens/cart_screen.dart';
import '../../features/cart/presentation/screens/checkout_screen.dart';
import '../../features/orders/presentation/screens/orders_screen.dart';
import '../../features/products/domain/product.dart';
import '../../features/products/presentation/screens/product_details_screen.dart';
import '../../features/products/presentation/screens/products_screen.dart';
import 'app_routes.dart';

/// Central navigation table.
///
/// Screens never construct a `MaterialPageRoute` themselves; they call the
/// typed helpers below. That keeps route names, argument types, and the
/// widget each route builds in a single file, and it means one screen can
/// push another without importing its class — which is what removed the
/// cross-screen imports this app used to carry (orders → cart, cart →
/// checkout, products → orders).
///
/// This is hand-written rather than code-generated: with five routes, a
/// generator would add a build step and a large generated file without
/// removing any of the decisions above.
abstract final class AppRouter {
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case AppRoutes.products:
        return _build(const ProductsScreen(), settings);

      case AppRoutes.cart:
        return _build(const CartScreen(), settings);

      case AppRoutes.checkout:
        return _build(const CheckoutScreen(), settings);

      case AppRoutes.orders:
        return _build(const OrdersScreen(), settings);

      case AppRoutes.productDetails:
        final args = settings.arguments;
        if (args is! Product) {
          return _build(
            _RouteErrorPage(
              message:
                  '${AppRoutes.productDetails} requires a Product argument, '
                  'got ${args.runtimeType}.',
            ),
            settings,
          );
        }
        return _build(ProductDetailsScreen(product: args), settings);

      default:
        return _build(
          _RouteErrorPage(message: 'No route defined for ${settings.name}.'),
          settings,
        );
    }
  }

  static Future<void> openCart(BuildContext context) =>
      Navigator.of(context).pushNamed<void>(AppRoutes.cart);

  static Future<void> openCheckout(BuildContext context) =>
      Navigator.of(context).pushNamed<void>(AppRoutes.checkout);

  static Future<void> openOrders(BuildContext context) =>
      Navigator.of(context).pushNamed<void>(AppRoutes.orders);

  static Future<void> openProductDetails(
    BuildContext context,
    Product product,
  ) => Navigator.of(
    context,
  ).pushNamed<void>(AppRoutes.productDetails, arguments: product);

  /// Returns to the store, discarding the rest of the stack — used after an
  /// order is placed, when going "back" into checkout would be nonsense.
  static void backToStore(BuildContext context) =>
      Navigator.of(context).popUntil((route) => route.isFirst);

  static MaterialPageRoute<dynamic> _build(
    Widget page,
    RouteSettings settings,
  ) {
    return MaterialPageRoute<dynamic>(builder: (_) => page, settings: settings);
  }
}

/// Visible failure for an unknown route or bad arguments — a programming
/// error should be obvious, not a blank screen.
class _RouteErrorPage extends StatelessWidget {
  const _RouteErrorPage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Navigation error')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
