import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/di/service_locator.dart';
import 'package:local_first_cart/features/cart/domain/cart_repository.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_validation_cubit.dart';
import 'package:local_first_cart/features/orders/domain/orders_repository.dart';
import 'package:local_first_cart/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:local_first_cart/features/products/domain/products_repository.dart';
import 'package:local_first_cart/features/products/presentation/cubit/products_cubit.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../support/fakes.dart';

/// Guards the registration conventions the app depends on. The cart and the
/// order history are shared singletons — two instances would mean two carts —
/// while screen-scoped cubits must be fresh per screen.
void main() {
  setUp(() {
    registerDependencies(
      storage: FakeLocalStorage(),
      server: MockServer(latency: Duration.zero),
    );
  });
  tearDown(resetDependencies);

  test('repositories are shared singletons behind their interfaces', () {
    expect(identical(getIt<CartRepository>(), getIt<CartRepository>()), isTrue);
    expect(
      identical(getIt<ProductsRepository>(), getIt<ProductsRepository>()),
      isTrue,
    );
    expect(
      identical(getIt<OrdersRepository>(), getIt<OrdersRepository>()),
      isTrue,
    );
  });

  test('app-wide cubits are singletons so state survives navigation', () {
    expect(
      identical(getIt<CartCubit>(), getIt<CartCubit>()),
      isTrue,
      reason: 'a second CartCubit would be a second, divergent cart',
    );
    expect(identical(getIt<OrdersCubit>(), getIt<OrdersCubit>()), isTrue);
  });

  test('screen-scoped cubits are factories', () {
    final firstProducts = getIt<ProductsCubit>();
    final secondProducts = getIt<ProductsCubit>();
    expect(identical(firstProducts, secondProducts), isFalse);

    final firstValidation = getIt<CartValidationCubit>();
    final secondValidation = getIt<CartValidationCubit>();
    expect(identical(firstValidation, secondValidation), isFalse);

    firstProducts.close();
    secondProducts.close();
    firstValidation.close();
    secondValidation.close();
  });
}
