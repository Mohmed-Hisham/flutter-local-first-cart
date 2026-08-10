import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';
import 'package:local_first_cart/features/cart/domain/cart_validation.dart';
import 'package:local_first_cart/features/cart/domain/reconciler.dart';

import '../../../support/fakes.dart';

LineVerdict verdict({
  String productId = 'p1',
  required LineVerdictKind kind,
  int requestedQuantity = 2,
  int approvedQuantity = 2,
  int localUnitPriceCents = 1000,
  int? serverUnitPriceCents = 1000,
}) {
  return LineVerdict(
    productId: productId,
    name: 'Test Product',
    kind: kind,
    requestedQuantity: requestedQuantity,
    approvedQuantity: approvedQuantity,
    localUnitPriceCents: localUnitPriceCents,
    serverUnitPriceCents: serverUnitPriceCents,
  );
}

void main() {
  group('CartReconciler.apply', () {
    test('a fully valid validation leaves the cart unchanged', () {
      final cart = Cart([buildCartItem(quantity: 2)]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([verdict(kind: LineVerdictKind.valid)]),
      );

      expect(result.quantityOf('p1'), 2);
      expect(result.items.single.unitPriceCents, 1000);
    });

    test('a reduced quantity is lowered to what the server approves', () {
      final cart = Cart([buildCartItem(quantity: 3)]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([
          verdict(
            kind: LineVerdictKind.quantityReduced,
            requestedQuantity: 3,
            approvedQuantity: 1,
          ),
        ]),
      );

      expect(result.quantityOf('p1'), 1);
    });

    test('a changed price is adopted from the server', () {
      final cart = Cart([buildCartItem(quantity: 2)]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([
          verdict(
            kind: LineVerdictKind.priceChanged,
            serverUnitPriceCents: 1200,
          ),
        ]),
      );

      expect(result.items.single.unitPriceCents, 1200);
      expect(result.subtotalCents, 2400);
    });

    test('unavailable and unknown products are removed', () {
      final cart = Cart([
        buildCartItem(productId: 'a'),
        buildCartItem(productId: 'b'),
        buildCartItem(productId: 'c'),
      ]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([
          verdict(productId: 'a', kind: LineVerdictKind.valid),
          verdict(
            productId: 'b',
            kind: LineVerdictKind.unavailable,
            approvedQuantity: 0,
          ),
          verdict(
            productId: 'c',
            kind: LineVerdictKind.notFound,
            approvedQuantity: 0,
            serverUnitPriceCents: null,
          ),
        ]),
      );

      expect(result.items.map((i) => i.productId), ['a']);
    });

    test('items the server did not mention are left untouched', () {
      final cart = Cart([
        buildCartItem(productId: 'a', quantity: 2),
        buildCartItem(productId: 'untouched', quantity: 4, knownStock: 9),
      ]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([verdict(productId: 'a', kind: LineVerdictKind.valid)]),
      );

      expect(result.quantityOf('untouched'), 4);
      expect(result.items, hasLength(2));
    });

    test('reconciled quantities become the new known stock ceiling', () {
      final cart = Cart([buildCartItem(quantity: 5, knownStock: 10)]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([
          verdict(
            kind: LineVerdictKind.quantityReduced,
            requestedQuantity: 5,
            approvedQuantity: 2,
          ),
        ]),
      );

      expect(result.increment('p1').quantityOf('p1'), 2);
    });

    test('a mixed validation applies every rule in one pass', () {
      final cart = Cart([
        buildCartItem(productId: 'ok', quantity: 1),
        buildCartItem(productId: 'less', quantity: 3),
        buildCartItem(productId: 'pricier', quantity: 2),
        buildCartItem(productId: 'gone', quantity: 1),
      ]);
      final result = CartReconciler.apply(
        cart,
        CartValidation([
          verdict(
            productId: 'ok',
            kind: LineVerdictKind.valid,
            requestedQuantity: 1,
            approvedQuantity: 1,
          ),
          verdict(
            productId: 'less',
            kind: LineVerdictKind.quantityReduced,
            requestedQuantity: 3,
            approvedQuantity: 1,
          ),
          verdict(
            productId: 'pricier',
            kind: LineVerdictKind.priceChanged,
            serverUnitPriceCents: 1500,
          ),
          verdict(
            productId: 'gone',
            kind: LineVerdictKind.unavailable,
            requestedQuantity: 1,
            approvedQuantity: 0,
          ),
        ]),
      );

      expect(result.items.map((i) => i.productId), ['ok', 'less', 'pricier']);
      expect(result.quantityOf('less'), 1);
      expect(result.findItem('pricier')!.unitPriceCents, 1500);
    });
  });

  group('CartReconciler.removeUnavailable', () {
    test('drops only the unfulfillable lines', () {
      final cart = Cart([
        buildCartItem(productId: 'a', quantity: 3),
        buildCartItem(productId: 'b'),
      ]);
      final result = CartReconciler.removeUnavailable(
        cart,
        CartValidation([
          verdict(
            productId: 'a',
            kind: LineVerdictKind.quantityReduced,
            requestedQuantity: 3,
            approvedQuantity: 1,
          ),
          verdict(
            productId: 'b',
            kind: LineVerdictKind.unavailable,
            approvedQuantity: 0,
          ),
        ]),
      );

      // 'a' keeps its conflicting quantity — that decision is the user's.
      expect(result.items.map((i) => i.productId), ['a']);
      expect(result.quantityOf('a'), 3);
    });

    test('returns the same cart when nothing was dropped', () {
      final cart = Cart([buildCartItem()]);
      final result = CartReconciler.removeUnavailable(
        cart,
        CartValidation([verdict(kind: LineVerdictKind.valid)]),
      );

      expect(result, cart);
    });
  });

  group('CartValidation', () {
    test('isFullyValid only when every line is valid', () {
      expect(
        CartValidation([verdict(kind: LineVerdictKind.valid)]).isFullyValid,
        isTrue,
      );
      expect(
        CartValidation([
          verdict(kind: LineVerdictKind.valid),
          verdict(productId: 'x', kind: LineVerdictKind.priceChanged),
        ]).isFullyValid,
        isFalse,
      );
    });

    test('conflicts lists exactly the non-valid lines', () {
      final validation = CartValidation([
        verdict(productId: 'a', kind: LineVerdictKind.valid),
        verdict(productId: 'b', kind: LineVerdictKind.unavailable),
      ]);

      expect(validation.conflicts.map((v) => v.productId), ['b']);
      expect(validation.hasDroppedItems, isTrue);
    });
  });
}
