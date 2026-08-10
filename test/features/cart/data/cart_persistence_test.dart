import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/errors/failures.dart';
import 'package:local_first_cart/core/result/result.dart';
import 'package:local_first_cart/features/cart/data/cart_local_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_remote_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_repository_impl.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../../../support/fakes.dart';

void main() {
  late FakeLocalStorage storage;
  late CartLocalDataSource local;
  late CartRepositoryImpl repository;

  setUp(() {
    storage = FakeLocalStorage();
    local = CartLocalDataSource(storage);
    repository = CartRepositoryImpl(
      local: local,
      remote: CartRemoteDataSource(MockServer(latency: Duration.zero)),
    );
  });

  group('round trip', () {
    test(
      'a saved cart is restored with quantities and prices intact',
      () async {
        final cart = const Cart.empty()
            .addProduct(
              buildProduct(id: 'a', unitPriceCents: 1500),
              quantity: 2,
            )
            .addProduct(buildProduct(id: 'b', unitPriceCents: 250));

        await repository.save(cart);
        final restored = await repository.load();

        expect(restored, isA<Success<Cart>>());
        final loaded = (restored as Success<Cart>).value;
        expect(loaded, cart);
        expect(loaded.quantityOf('a'), 2);
        expect(loaded.subtotalCents, cart.subtotalCents);
      },
    );

    test('a quantity change is persisted', () async {
      var cart = const Cart.empty().addProduct(buildProduct());
      await repository.save(cart);

      cart = cart.increment('p1');
      await repository.save(cart);

      expect(local.readCart().quantityOf('p1'), 2);
    });

    test('clear wipes the persisted cart', () async {
      await repository.save(const Cart.empty().addProduct(buildProduct()));
      await repository.clear();

      expect(local.readCart().isEmpty, isTrue);
    });

    test('loading with nothing stored yields an empty cart', () async {
      final result = await repository.load();

      expect((result as Success<Cart>).value.isEmpty, isTrue);
    });
  });

  group('corrupted local data', () {
    test('a non-list payload falls back to an empty cart', () async {
      storage.store['cart.items'] = 'not-a-cart';

      final result = await repository.load();

      expect((result as Success<Cart>).value.isEmpty, isTrue);
    });

    test('malformed lines are skipped, valid ones survive', () async {
      storage.store['cart.items'] = [
        {
          'productId': 'good',
          'name': 'Good',
          'unitPriceCents': 500,
          'quantity': 2,
          'icon': 'generic',
          'knownStock': 5,
        },
        {'productId': '', 'quantity': 1, 'unitPriceCents': 100}, // no id
        {'productId': 'zero', 'quantity': 0, 'unitPriceCents': 100}, // qty 0
        {'productId': 'typed', 'quantity': 'two', 'unitPriceCents': 100},
        'garbage',
      ];

      final result = await repository.load();
      final cart = (result as Success<Cart>).value;

      expect(cart.items.map((i) => i.productId), ['good']);
      expect(cart.quantityOf('good'), 2);
    });

    test('missing optional fields fall back to defaults', () async {
      storage.store['cart.items'] = [
        {'productId': 'p1', 'quantity': 3, 'unitPriceCents': 700},
      ];

      final cart = (await repository.load() as Success<Cart>).value;

      expect(cart.items.single.name, 'Unknown product');
      expect(cart.items.single.icon, 'generic');
      expect(cart.items.single.knownStock, 3);
    });
  });

  group('storage errors', () {
    test('a read failure surfaces as a StorageFailure', () async {
      storage.failReads = true;

      final result = await repository.load();

      expect(result, isA<FailureResult<Cart>>());
      expect((result as FailureResult<Cart>).failure, isA<StorageFailure>());
    });

    test('a write failure surfaces as a StorageFailure', () async {
      storage.failWrites = true;

      final result = await repository.save(
        const Cart.empty().addProduct(buildProduct()),
      );

      expect((result as FailureResult<void>).failure, isA<StorageFailure>());
    });
  });
}
