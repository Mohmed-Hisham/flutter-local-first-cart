import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/errors/failures.dart';
import 'package:local_first_cart/core/result/result.dart';
import 'package:local_first_cart/features/cart/data/cart_local_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_remote_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_repository_impl.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';
import 'package:local_first_cart/features/cart/domain/cart_repository.dart';
import 'package:local_first_cart/features/cart/domain/cart_validation.dart';
import 'package:local_first_cart/features/cart/domain/reconciler.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_validation_cubit.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_validation_state.dart';
import 'package:local_first_cart/features/products/data/products_remote_data_source.dart';
import 'package:local_first_cart/features/products/data/products_repository_impl.dart';
import 'package:local_first_cart/features/products/domain/product.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../../support/fakes.dart';

/// End-to-end over the real mock server: catalog → local cart → validation →
/// reconciliation. Only storage is faked.
void main() {
  late MockServer server;
  late FakeLocalStorage storage;
  late CartRepository repository;
  late ProductsRepositoryImpl products;

  setUp(() {
    server = MockServer(latency: Duration.zero);
    storage = FakeLocalStorage();
    repository = CartRepositoryImpl(
      local: CartLocalDataSource(storage),
      remote: CartRemoteDataSource(server),
    );
    products = ProductsRepositoryImpl(ProductsRemoteDataSource(server));
  });

  Future<Product> product(String id) async {
    final result = await products.getProducts();
    return (result as Success<List<Product>>).value.firstWhere(
      (p) => p.id == id,
    );
  }

  Future<CartValidation> validate(Cart cart) async {
    final result = await repository.validate(cart);
    return (result as Success<CartValidation>).value;
  }

  group('successful validation', () {
    test('a cart built from the current catalog is fully valid', () async {
      final cart = const Cart.empty()
          .addProduct(await product('wireless-headphones'), quantity: 2)
          .addProduct(await product('desk-mat'));

      final validation = await validate(cart);

      expect(validation.isFullyValid, isTrue);
      expect(validation.conflicts, isEmpty);
    });

    test('validating an empty cart is rejected as a bad request', () async {
      final result = await repository.validate(const Cart.empty());

      expect((result as FailureResult).failure, isA<ValidationFailure>());
    });
  });

  group('stock conflict', () {
    test('a shortfall is reported with the approved quantity', () async {
      final cart = const Cart.empty().addProduct(
        await product('wireless-headphones'),
        quantity: 3,
      );
      server.applyScenario(ServerScenario.stockConflict);

      final validation = await validate(cart);
      final verdict = validation.verdicts.single;

      expect(validation.isFullyValid, isFalse);
      expect(verdict.kind, LineVerdictKind.quantityReduced);
      expect(verdict.requestedQuantity, 3);
      expect(verdict.approvedQuantity, 1);
    });

    test('reconciling a shortfall lowers the local quantity', () async {
      final cart = const Cart.empty().addProduct(
        await product('wireless-headphones'),
        quantity: 3,
      );
      server.applyScenario(ServerScenario.stockConflict);

      final reconciled = CartReconciler.apply(cart, await validate(cart));

      expect(reconciled.quantityOf('wireless-headphones'), 1);
      expect((await validate(reconciled)).isFullyValid, isTrue);
    });
  });

  group('price change', () {
    test('a price move is detected with both prices', () async {
      final cart = const Cart.empty().addProduct(
        await product('mechanical-keyboard'),
      );
      server.applyScenario(ServerScenario.priceChange);

      final verdict = (await validate(cart)).verdicts.single;

      expect(verdict.kind, LineVerdictKind.priceChanged);
      expect(verdict.localUnitPriceCents, 8900);
      expect(verdict.serverUnitPriceCents, 10700);
      expect(verdict.priceDeltaCents, 1800);
    });

    test('reconciling adopts the server price', () async {
      final cart = const Cart.empty().addProduct(
        await product('mechanical-keyboard'),
        quantity: 2,
      );
      server.applyScenario(ServerScenario.priceChange);

      final reconciled = CartReconciler.apply(cart, await validate(cart));

      expect(reconciled.subtotalCents, 2 * 10700);
      expect((await validate(reconciled)).isFullyValid, isTrue);
    });
  });

  group('unavailable product', () {
    test('a discontinued product is reported as unavailable', () async {
      final cart = const Cart.empty()
          .addProduct(await product('usb-c-hub'))
          .addProduct(await product('desk-mat'));
      server.applyScenario(ServerScenario.productUnavailable);

      final validation = await validate(cart);
      final hub = validation.verdicts.firstWhere(
        (v) => v.productId == 'usb-c-hub',
      );

      expect(hub.kind, LineVerdictKind.unavailable);
      expect(hub.approvedQuantity, 0);
      expect(validation.hasDroppedItems, isTrue);
    });

    test('reconciling removes it and keeps the rest', () async {
      final cart = const Cart.empty()
          .addProduct(await product('usb-c-hub'))
          .addProduct(await product('desk-mat'));
      server.applyScenario(ServerScenario.productUnavailable);

      final reconciled = CartReconciler.apply(cart, await validate(cart));

      expect(reconciled.items.map((i) => i.productId), ['desk-mat']);
    });

    test(
      'a product the server has never heard of is reported as not found',
      () async {
        final cart = Cart([buildCartItem(productId: 'ghost-product')]);

        final verdict = (await validate(cart)).verdicts.single;

        expect(verdict.kind, LineVerdictKind.notFound);
        expect(verdict.serverUnitPriceCents, isNull);
      },
    );
  });

  group('network failure', () {
    test('a failed validation returns a NetworkFailure', () async {
      final cart = const Cart.empty().addProduct(await product('desk-mat'));
      server.applyScenario(ServerScenario.networkError);

      final result = await repository.validate(cart);

      expect((result as FailureResult).failure, isA<NetworkFailure>());
    });

    test('a network failure leaves the local cart untouched', () async {
      final cubit = CartCubit(repository);
      final validationCubit = CartValidationCubit(repository);
      await cubit.addProduct(await product('desk-mat'), quantity: 2);
      server.applyScenario(ServerScenario.networkError);

      await validationCubit.validate(cubit.state.cart);

      expect(validationCubit.state.status, ValidationStatus.failed);
      expect(cubit.state.cart.quantityOf('desk-mat'), 2);
      expect(CartLocalDataSource(storage).readCart().quantityOf('desk-mat'), 2);

      // Recovering the connection makes the same cart validate cleanly.
      server.applyScenario(ServerScenario.normal);
      await validationCubit.validate(cubit.state.cart);
      expect(validationCubit.state.status, ValidationStatus.approved);

      await cubit.close();
      await validationCubit.close();
    });
  });

  group('placing an order', () {
    test('a valid cart is accepted and decrements server stock', () async {
      final cart = const Cart.empty().addProduct(
        await product('monitor-27'),
        quantity: 2,
      );

      final placement = await repository.placeOrder(cart);

      expect(
        (placement as Success<OrderPlacement>).value,
        isA<OrderAccepted>(),
      );
      expect((await product('monitor-27')).stock, 1);
    });

    test('an order that outran its validation comes back rejected', () async {
      final cart = const Cart.empty().addProduct(
        await product('wireless-headphones'),
        quantity: 3,
      );
      expect((await validate(cart)).isFullyValid, isTrue);

      // Stock moves after validation but before submission.
      server.applyScenario(ServerScenario.stockConflict);
      final placement = await repository.placeOrder(cart);
      final outcome = (placement as Success<OrderPlacement>).value;

      expect(outcome, isA<OrderRejected>());
      expect(
        (outcome as OrderRejected).validation.conflicts.single.kind,
        LineVerdictKind.quantityReduced,
      );
    });

    test('the validation cubit surfaces a rejection as a conflict', () async {
      final validationCubit = CartValidationCubit(repository);
      final cart = const Cart.empty().addProduct(
        await product('wireless-headphones'),
        quantity: 3,
      );
      server.applyScenario(ServerScenario.stockConflict);

      await validationCubit.placeOrder(cart);

      expect(validationCubit.state.status, ValidationStatus.conflicted);
      expect(validationCubit.state.validation, isNotNull);
      await validationCubit.close();
    });

    test('an accepted order sets the ordered status with an id', () async {
      final validationCubit = CartValidationCubit(repository);
      final cart = const Cart.empty().addProduct(await product('desk-mat'));

      await validationCubit.placeOrder(cart);

      expect(validationCubit.state.status, ValidationStatus.ordered);
      expect(validationCubit.state.orderId, startsWith('ORD-'));
      await validationCubit.close();
    });

    test('an empty cart cannot be ordered', () async {
      final validationCubit = CartValidationCubit(repository);

      await validationCubit.placeOrder(const Cart.empty());

      expect(validationCubit.state.status, ValidationStatus.failed);
      await validationCubit.close();
    });
  });
}
