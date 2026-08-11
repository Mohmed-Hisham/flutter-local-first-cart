import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/di/service_locator.dart';
import '../core/routes/app_router.dart';
import '../core/routes/app_routes.dart';
import '../features/cart/presentation/cubit/cart_cubit.dart';
import '../features/orders/presentation/cubit/orders_cubit.dart';
import 'theme.dart';

/// App shell.
///
/// [CartCubit] and [OrdersCubit] are provided once, above the navigator, so
/// the cart survives navigation and is restored exactly once per launch.
/// Screen-scoped cubits are created by the screens themselves.
class LocalFirstCartApp extends StatelessWidget {
  const LocalFirstCartApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => getIt<CartCubit>()..restore()),
        BlocProvider(create: (_) => getIt<OrdersCubit>()..load()),
      ],
      child: MaterialApp(
        title: 'Local-First Cart',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        initialRoute: AppRoutes.products,
        onGenerateRoute: AppRouter.onGenerateRoute,
      ),
    );
  }
}
