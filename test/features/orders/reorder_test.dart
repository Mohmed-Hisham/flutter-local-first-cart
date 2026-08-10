import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/features/cart/data/cart_local_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_remote_data_source.dart';
import 'package:local_first_cart/features/cart/data/cart_repository_impl.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';
import 'package:local_first_cart/features/cart/presentation/cubit/cart_cubit.dart';
import 'package:local_first_cart/features/orders/data/orders_local_data_source.dart';
import 'package:local_first_cart/features/orders/data/orders_repository_impl.dart';
import 'package:local_first_cart/features/orders/domain/order.dart';
import 'package:local_first_cart/features/orders/domain/reorder_planner.dart';
import 'package:local_first_cart/features/orders/presentation/cubit/orders_cubit.dart';
import 'package:local_first_cart/features/orders/presentation/cubit/orders_state.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../../support/fakes.dart';

const _line = OrderLine(
  productId: 'p1',
  name: 'Test Product',
  unitPriceCents: 1000,
  quantity: 2,
  icon: 'generic',
);

Cart cartWith({required int quantity}) =>
    const Cart.empty().addProduct(buildProduct(), quantity: quantity);

void main() {
  group('ReorderPlanner', () {
    test('turns order lines into cart additions', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: [buildProduct()],
      );

      expect(plan.skipped, isEmpty);
      expect(plan.additions.single.quantity, 2);
      expect(plan.additions.single.product.id, 'p1');
    });

    test('uses the current catalog price, not the price on the order', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(
          lines: const [
            OrderLine(
              productId: 'p1',
              name: 'Test Product',
              unitPriceCents: 1000,
              quantity: 1,
              icon: 'generic',
            ),
          ],
        ),
        catalog: [buildProduct(unitPriceCents: 1400)],
      );

      expect(plan.additions.single.product.unitPriceCents, 1400);
    });

    test('skips products that are no longer sold', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: const [],
      );

      expect(plan.additions, isEmpty);
      expect(plan.isEmpty, isTrue);
      expect(plan.skipped.single.reason, ReorderSkipReason.noLongerSold);
    });

    test('skips products that are out of stock', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: [buildProduct(stock: 0)],
      );

      expect(plan.additions, isEmpty);
      expect(plan.skipped.single.reason, ReorderSkipReason.outOfStock);
    });

    test('skips unavailable products', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: [buildProduct(available: false)],
      );

      expect(plan.skipped.single.reason, ReorderSkipReason.outOfStock);
    });

    test('a partly fulfillable order keeps the valid lines', () {
      final plan = ReorderPlanner.plan(
        order: buildOrder(
          lines: const [
            OrderLine(
              productId: 'ok',
              name: 'OK',
              unitPriceCents: 100,
              quantity: 1,
              icon: 'generic',
            ),
            OrderLine(
              productId: 'gone',
              name: 'Gone',
              unitPriceCents: 100,
              quantity: 1,
              icon: 'generic',
            ),
          ],
        ),
        catalog: [buildProduct(id: 'ok')],
      );

      expect(plan.isPartial, isTrue);
      expect(plan.additions.single.product.id, 'ok');
      expect(plan.skipped.single.line.productId, 'gone');
    });
  });

  group('reorder into the local cart', () {
    late FakeLocalStorage storage;
    late CartCubit cart;

    setUp(() {
      storage = FakeLocalStorage();
      cart = CartCubit(
        CartRepositoryImpl(
          local: CartLocalDataSource(storage),
          remote: CartRemoteDataSource(MockServer(latency: Duration.zero)),
        ),
      );
    });

    tearDown(() => cart.close());

    test('valid items land in the cart and are persisted', () async {
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: [buildProduct()],
      );

      final applied = await cart.addProducts(plan.additions);

      expect(applied, 1);
      expect(cart.state.cart.quantityOf('p1'), 2);
      expect(CartLocalDataSource(storage).readCart().quantityOf('p1'), 2);
    });

    test('reordering merges into an existing line', () async {
      await cart.addProduct(buildProduct(), quantity: 1);
      final plan = ReorderPlanner.plan(
        order: buildOrder(lines: const [_line]),
        catalog: [buildProduct()],
      );

      await cart.addProducts(plan.additions);

      expect(cart.state.cart.items, hasLength(1));
      expect(cart.state.cart.quantityOf('p1'), 3);
    });

    test(
      'reordering more than stock clamps to what is locally known',
      () async {
        final plan = ReorderPlanner.plan(
          order: buildOrder(
            lines: const [
              OrderLine(
                productId: 'p1',
                name: 'Test Product',
                unitPriceCents: 1000,
                quantity: 9,
                icon: 'generic',
              ),
            ],
          ),
          catalog: [buildProduct(stock: 4)],
        );

        await cart.addProducts(plan.additions);

        expect(cart.state.cart.quantityOf('p1'), 4);
      },
    );
  });

  group('order history', () {
    test('a placed order is recorded and restored newest-first', () async {
      final storage = FakeLocalStorage();
      final repository = OrdersRepositoryImpl(OrdersLocalDataSource(storage));
      var tick = DateTime.utc(2026, 1, 1);
      final cubit = OrdersCubit(
        repository,
        clock: () => tick = tick.add(const Duration(hours: 1)),
      );

      await cubit.recordPlacedOrder(
        orderId: 'ORD-1',
        cart: cartWith(quantity: 1),
      );
      await cubit.recordPlacedOrder(
        orderId: 'ORD-2',
        cart: cartWith(quantity: 2),
      );

      final reloaded = OrdersCubit(repository);
      await reloaded.load();

      expect(reloaded.state.status, OrdersStatus.success);
      expect(reloaded.state.orders.map((o) => o.id), ['ORD-2', 'ORD-1']);
      expect(reloaded.state.orders.first.itemCount, 2);

      await cubit.close();
      await reloaded.close();
    });

    test('an order snapshots the price that was charged', () async {
      final storage = FakeLocalStorage();
      final cubit = OrdersCubit(
        OrdersRepositoryImpl(OrdersLocalDataSource(storage)),
        clock: () => DateTime.utc(2026, 1, 1),
      );

      await cubit.recordPlacedOrder(
        orderId: 'ORD-1',
        cart: cartWith(quantity: 2),
      );

      final order = cubit.state.orders.single;
      expect(order.lines.single.unitPriceCents, 1000);
      expect(order.totalCents, greaterThan(0));
      await cubit.close();
    });

    test('history survives corrupted records', () async {
      final storage = FakeLocalStorage({
        'orders.history': [
          {
            'id': 'ORD-9',
            'placedAtMs': 1,
            'totalCents': 500,
            'lines': [
              {
                'productId': 'p1',
                'name': 'P',
                'unitPriceCents': 500,
                'quantity': 1,
                'icon': 'generic',
              },
            ],
          },
          {'id': '', 'placedAtMs': 2, 'lines': []},
          'garbage',
        ],
      });
      final cubit = OrdersCubit(
        OrdersRepositoryImpl(OrdersLocalDataSource(storage)),
      );

      await cubit.load();

      expect(cubit.state.orders.map((o) => o.id), ['ORD-9']);
      await cubit.close();
    });
  });
}
