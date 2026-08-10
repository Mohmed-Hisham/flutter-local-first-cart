import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';

import '../../../support/fakes.dart';

void main() {
  group('Cart.addProduct', () {
    test('adding a product creates a cart line', () {
      final cart = const Cart.empty().addProduct(buildProduct());

      expect(cart.items, hasLength(1));
      expect(cart.items.single.productId, 'p1');
      expect(cart.items.single.quantity, 1);
      expect(cart.items.single.unitPriceCents, 1000);
    });

    test('adding the same product increases quantity, not lines', () {
      final product = buildProduct();
      final cart = const Cart.empty()
          .addProduct(product)
          .addProduct(product, quantity: 2);

      expect(cart.items, hasLength(1));
      expect(cart.quantityOf('p1'), 3);
    });

    test('the line is clamped to locally known stock', () {
      final cart = const Cart.empty().addProduct(
        buildProduct(stock: 2),
        quantity: 5,
      );

      expect(cart.quantityOf('p1'), 2);
    });

    test('never exceeds the per-line ceiling regardless of stock', () {
      final cart = const Cart.empty().addProduct(
        buildProduct(stock: 500),
        quantity: 500,
      );

      expect(cart.quantityOf('p1'), Cart.maxQuantityPerLine);
    });

    test('unavailable and out-of-stock products are rejected', () {
      final unavailable = const Cart.empty().addProduct(
        buildProduct(available: false),
      );
      final outOfStock = const Cart.empty().addProduct(buildProduct(stock: 0));

      expect(unavailable.isEmpty, isTrue);
      expect(outOfStock.isEmpty, isTrue);
    });

    test('a non-positive quantity does not change the cart', () {
      final cart = const Cart.empty().addProduct(buildProduct(), quantity: 0);

      expect(cart.isEmpty, isTrue);
    });

    test('re-adding refreshes the price snapshot from the newer product', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(unitPriceCents: 1000))
          .addProduct(buildProduct(unitPriceCents: 1200));

      expect(cart.items.single.unitPriceCents, 1200);
      expect(cart.quantityOf('p1'), 2);
    });
  });

  group('Cart quantity rules', () {
    test('increment raises the quantity by one', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct())
          .increment('p1');

      expect(cart.quantityOf('p1'), 2);
    });

    test('decrementing the last unit removes the line', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct())
          .decrement('p1');

      expect(cart.isEmpty, isTrue);
    });

    test('quantity can never become negative', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct())
          .decrement('p1')
          .decrement('p1');

      expect(cart.isEmpty, isTrue);
      expect(cart.quantityOf('p1'), 0);
    });

    test('setQuantity to zero removes the line', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(), quantity: 3)
          .setQuantity('p1', 0);

      expect(cart.contains('p1'), isFalse);
    });

    test('setQuantity is clamped to known stock', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(stock: 4))
          .setQuantity('p1', 10);

      expect(cart.quantityOf('p1'), 4);
    });

    test('operations on a product not in the cart are a no-op', () {
      const cart = Cart.empty();

      expect(cart.increment('missing'), cart);
      expect(cart.decrement('missing'), cart);
      expect(cart.removeProduct('missing'), cart);
    });
  });

  group('Cart removal', () {
    test('remove drops the whole line regardless of quantity', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(), quantity: 5)
          .removeProduct('p1');

      expect(cart.isEmpty, isTrue);
    });

    test('clear empties every line', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(id: 'a'))
          .addProduct(buildProduct(id: 'b'))
          .clear();

      expect(cart.isEmpty, isTrue);
    });
  });

  group('Cart totals', () {
    test('subtotal is the sum of the line totals', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(id: 'a', unitPriceCents: 1250), quantity: 2)
          .addProduct(buildProduct(id: 'b', unitPriceCents: 999));

      expect(cart.subtotalCents, 2 * 1250 + 999);
    });

    test('totalQuantity counts units, not lines', () {
      final cart = const Cart.empty()
          .addProduct(buildProduct(id: 'a'), quantity: 3)
          .addProduct(buildProduct(id: 'b'), quantity: 2);

      expect(cart.items, hasLength(2));
      expect(cart.totalQuantity, 5);
    });

    test('shipping is charged below the free-shipping threshold', () {
      final cart = const Cart.empty().addProduct(
        buildProduct(unitPriceCents: 1000),
      );

      expect(cart.shippingCents, Cart.flatShippingCents);
      expect(cart.totalCents, 1000 + Cart.flatShippingCents);
    });

    test('shipping is waived at or above the threshold', () {
      final cart = const Cart.empty().addProduct(
        buildProduct(unitPriceCents: Cart.freeShippingThresholdCents),
      );

      expect(cart.shippingCents, 0);
      expect(cart.totalCents, Cart.freeShippingThresholdCents);
    });

    test('an empty cart totals zero, with no shipping', () {
      const cart = Cart.empty();

      expect(cart.subtotalCents, 0);
      expect(cart.shippingCents, 0);
      expect(cart.totalCents, 0);
    });
  });
}
