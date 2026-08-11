import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/app/app.dart';
import 'package:local_first_cart/core/di/service_locator.dart';
import 'package:local_first_cart/mock_server/mock_server.dart';

import '../../../support/fakes.dart';

/// The typed-quantity path: validation blocks impossible input, and a valid
/// entry goes through [CartCubit] — no network call, no page reload.
void main() {
  late FakeLocalStorage storage;

  Future<void> bootToCartWithOneItem(WidgetTester tester) async {
    await resetDependencies();
    registerDependencies(
      storage: storage,
      server: MockServer(latency: Duration.zero),
    );
    await tester.pumpWidget(const LocalFirstCartApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add_shopping_cart_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.shopping_cart_outlined));
    await tester.pumpAndSettle();
  }

  setUp(() => storage = FakeLocalStorage());
  tearDown(resetDependencies);

  testWidgets('tapping the quantity opens a field prefilled with it', (
    tester,
  ) async {
    await bootToCartWithOneItem(tester);

    await tester.tap(find.byTooltip('Set quantity'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextFormField, '1'), findsOneWidget);
  });

  testWidgets('a quantity above known stock is rejected and the cart is '
      'untouched', (tester) async {
    await bootToCartWithOneItem(tester);

    await tester.tap(find.byTooltip('Set quantity'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '999');
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    // Dialog stayed open with an error; nothing was committed.
    expect(find.text('Update'), findsOneWidget);
    expect(find.textContaining('in stock'), findsWidgets);
  });

  testWidgets('a valid quantity is applied to the local cart', (tester) async {
    await bootToCartWithOneItem(tester);

    await tester.tap(find.byTooltip('Set quantity'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), '4');
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Update'), findsNothing, reason: 'dialog closed');
    expect(find.text('4'), findsOneWidget);

    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
