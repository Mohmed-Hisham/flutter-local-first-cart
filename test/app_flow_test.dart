import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/app/app.dart';
import 'package:local_first_cart/core/storage/local_storage.dart';
import 'package:local_first_cart/core/di/service_locator.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import 'support/fakes.dart';

/// Widget-level proof of the two behaviours the project is about:
/// a cart mutation shows up without any network round-trip, and the cart is
/// still there after a full restart.
void main() {
  late FakeLocalStorage storage;

  Future<void> bootApp(WidgetTester tester) async {
    await resetDependencies();
    registerDependencies(
      storage: storage,
      server: MockServer(latency: Duration.zero),
    );
    await tester.pumpWidget(const LocalFirstCartApp());
    await tester.pumpAndSettle();
  }

  setUp(() => storage = FakeLocalStorage());
  tearDown(resetDependencies);

  testWidgets('adding a product updates the cart badge immediately', (
    tester,
  ) async {
    await bootApp(tester);

    expect(find.text('Wireless Headphones'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pump(); // a single frame — no settle, no awaited request

    expect(find.text('In cart: 1'), findsOneWidget);

    // Let the write-behind and the snackbar timer complete before teardown.
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });

  testWidgets('the cart survives a restart', (tester) async {
    await bootApp(tester);
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pumpAndSettle();

    // Same storage, brand new app + object graph.
    await bootApp(tester);
    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.pumpAndSettle();

    expect(find.text('Wireless Headphones'), findsOneWidget);
    expect(find.text('Your cart is empty'), findsNothing);
  });

  testWidgets('a stock conflict is presented for reconciliation', (
    tester,
  ) async {
    await bootApp(tester);
    // Three headphones locally, then the server drops stock to one.
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
      await tester.pump();
    }
    await tester.pumpAndSettle();
    getIt<MockServer>().applyScenario(ServerScenario.stockConflict);

    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Validate & checkout'));
    await tester.pumpAndSettle();

    expect(find.text('The server sees things differently'), findsOneWidget);
    expect(find.text('Quantity changed'), findsOneWidget);

    await tester.tap(find.text('Apply changes'));
    await tester.pumpAndSettle();

    expect(find.text('Your cart is up to date'), findsOneWidget);
    expect(
      CartQuantityProbe.of(storage),
      1,
      reason: 'the reconciled quantity must have been persisted',
    );
  });

  testWidgets('a network failure keeps the cart intact', (tester) async {
    await bootApp(tester);
    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    // Long enough for the confirmation snackbar to clear the action bar.
    await tester.pumpAndSettle(const Duration(seconds: 3));
    getIt<MockServer>().applyScenario(ServerScenario.networkError);

    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Validate & checkout'));
    await tester.pumpAndSettle();

    expect(find.text('Validation failed'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('Wireless Headphones'), findsOneWidget);
    expect(CartQuantityProbe.of(storage), 1);
  });
}

/// Reads the persisted quantity straight out of storage, to assert on what
/// actually reached the disk rather than on what the UI shows.
abstract final class CartQuantityProbe {
  static int of(LocalStorage storage) {
    final raw = storage.read('cart.items');
    if (raw is! List || raw.isEmpty) return 0;
    return (raw.first as Map)['quantity'] as int;
  }
}
