import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/state/async_state.dart';
import 'package:local_first_cart/core/widgets/generic_state_builder.dart';

void main() {
  Future<void> pumpBuilder(
    WidgetTester tester,
    AsyncState<List<String>> state, {
    VoidCallback? onRetry,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GenericStateBuilder<List<String>>(
            state: state,
            onRetry: onRetry,
            isEmpty: (items) => items.isEmpty,
            emptyBuilder: (_) => const Text('empty'),
            builder: (_, items) => Text(items.join(',')),
          ),
        ),
      ),
    );
  }

  testWidgets('shows a spinner while loading with no data', (tester) async {
    await pumpBuilder(tester, const AsyncState<List<String>>.loading());
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('shows content, not a spinner, when loading over existing data', (
    tester,
  ) async {
    await pumpBuilder(
      tester,
      const AsyncState<List<String>>.loading(data: ['a']),
    );
    expect(find.text('a'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets(
    'shows the error view with a retry action when there is no data',
    (tester) async {
      var retried = false;
      await pumpBuilder(
        tester,
        const AsyncState<List<String>>.failure('no disk'),
        onRetry: () => retried = true,
      );

      expect(find.text('no disk'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      expect(retried, isTrue);
    },
  );

  testWidgets('keeps showing content when an error arrives over data', (
    tester,
  ) async {
    await pumpBuilder(
      tester,
      const AsyncState<List<String>>.failure('write failed', data: ['a']),
    );
    expect(
      find.text('a'),
      findsOneWidget,
      reason: 'a failed write must not hide a cart the user can still edit',
    );
    expect(find.text('Retry'), findsNothing);
  });

  testWidgets('uses the caller-supplied emptiness rule', (tester) async {
    await pumpBuilder(tester, const AsyncState<List<String>>.success([]));
    expect(find.text('empty'), findsOneWidget);
  });

  testWidgets('renders data through the builder', (tester) async {
    await pumpBuilder(
      tester,
      const AsyncState<List<String>>.success(['a', 'b']),
    );
    expect(find.text('a,b'), findsOneWidget);
  });
}
