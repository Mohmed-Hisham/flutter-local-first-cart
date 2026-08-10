import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/features/cart/data/cart_local_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_remote_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_repository_impl.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';
import 'package:local_first_cart/features/cart/domain/cart_validation.dart';
import 'package:local_first_cart/features/cart/domain/product_quantity.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_state.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../../../support/fakes.dart';

void main() {
  late FakeLocalStorage storage;
  late CartLocalDataSource local;
  late CartCubit cubit;

  CartCubit buildCubit() => CartCubit(
    CartRepositoryImpl(
      local: local,
      remote: CartRemoteDataSource(MockServer(latency: Duration.zero)),
    ),
  );

  setUp(() {
    storage = FakeLocalStorage();
    local = CartLocalDataSource(storage);
    cubit = buildCubit();
  });

  tearDown(() => cubit.close());

  group('restore', () {
    test('restores the persisted cart on startup', () async {
      await cubit.addProduct(buildProduct(), quantity: 2);

      final restarted = buildCubit();
      await restarted.restore();

      expect(restarted.state.status, CartStatus.ready);
      expect(restarted.state.cart.quantityOf('p1'), 2);
      await restarted.close();
    });

    test('an empty store restores an empty, ready cart', () async {
      await cubit.restore();

      expect(cubit.state.status, CartStatus.ready);
      expect(cubit.state.isEmpty, isTrue);
    });

    test('an unreadable store reports a restore failure', () async {
      storage.failReads = true;

      await cubit.restore();

      expect(cubit.state.status, CartStatus.restoreFailed);
      expect(cubit.state.persistenceError, isNotNull);
    });
  });

  group('local mutations', () {
    test('the new cart is emitted before persistence completes', () {
      // No await: the emit is synchronous, the write is not.
      cubit.addProduct(buildProduct());

      expect(cubit.state.cart.quantityOf('p1'), 1);
      expect(storage.store['cart.items'], isNull);
    });

    test('every mutation is written through to storage', () async {
      await cubit.addProduct(buildProduct(), quantity: 3);
      await cubit.decrement('p1');

      expect(local.readCart().quantityOf('p1'), 2);
    });

    test('clear empties both the state and the store', () async {
      await cubit.addProduct(buildProduct());
      await cubit.clear();

      expect(cubit.state.isEmpty, isTrue);
      expect(local.readCart().isEmpty, isTrue);
    });

    test(
      'adding an out-of-stock product reports an error, cart unchanged',
      () async {
        await cubit.addProduct(buildProduct(stock: 0));

        expect(cubit.state.isEmpty, isTrue);
        expect(cubit.state.feedback?.isError, isTrue);
      },
    );

    test(
      'adding beyond known stock reports how much was actually added',
      () async {
        await cubit.addProduct(buildProduct(stock: 2), quantity: 5);

        expect(cubit.state.cart.quantityOf('p1'), 2);
        expect(cubit.state.feedback?.message, contains('Only 2 more'));
      },
    );
  });

  group('persistence failure', () {
    test('a failed write keeps the in-memory cart and warns', () async {
      storage.failWrites = true;

      await cubit.addProduct(buildProduct(), quantity: 2);

      expect(cubit.state.cart.quantityOf('p1'), 2);
      expect(cubit.state.persistenceError, isNotNull);
    });

    test('a later successful write clears the warning', () async {
      storage.failWrites = true;
      await cubit.addProduct(buildProduct());
      expect(cubit.state.persistenceError, isNotNull);

      storage.failWrites = false;
      await cubit.increment('p1');

      expect(cubit.state.persistenceError, isNull);
    });
  });

  group('batch additions', () {
    test('addProducts merges a batch and reports how many applied', () async {
      final applied = await cubit.addProducts([
        ProductQuantity(buildProduct(id: 'a'), 2),
        ProductQuantity(buildProduct(id: 'b'), 1),
        ProductQuantity(buildProduct(id: 'c', stock: 0), 1),
      ]);

      expect(applied, 2);
      expect(cubit.state.cart.items.map((i) => i.productId), ['a', 'b']);
      expect(local.readCart().totalQuantity, 3);
    });
  });

  group('applying server truth', () {
    test('applyValidation reconciles and persists the result', () async {
      await cubit.addProduct(buildProduct(id: 'a', stock: 5), quantity: 3);
      await cubit.addProduct(buildProduct(id: 'b'), quantity: 1);

      await cubit.applyValidation(
        CartValidation([
          const LineVerdict(
            productId: 'a',
            name: 'A',
            kind: LineVerdictKind.quantityReduced,
            requestedQuantity: 3,
            approvedQuantity: 1,
            localUnitPriceCents: 1000,
            serverUnitPriceCents: 1000,
          ),
          const LineVerdict(
            productId: 'b',
            name: 'B',
            kind: LineVerdictKind.unavailable,
            requestedQuantity: 1,
            approvedQuantity: 0,
            localUnitPriceCents: 1000,
            serverUnitPriceCents: 1000,
          ),
        ]),
      );

      expect(cubit.state.cart.quantityOf('a'), 1);
      expect(cubit.state.cart.contains('b'), isFalse);
      expect(local.readCart(), cubit.state.cart);
    });
  });

  test('onOrderPlaced empties the cart and the store', () async {
    await cubit.addProduct(buildProduct());

    await cubit.onOrderPlaced();

    expect(cubit.state.cart, const Cart.empty());
    expect(local.readCart().isEmpty, isTrue);
  });
}
