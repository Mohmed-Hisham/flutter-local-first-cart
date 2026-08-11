import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/state/async_state.dart';

void main() {
  group('AsyncState transitions', () {
    test('initial is neither loading, errored, nor populated', () {
      const state = AsyncState<int>.initial();
      expect(state.isInitial, isTrue);
      expect(state.isSuccess, isFalse);
      expect(state.hasData, isFalse);
      expect(state.hasError, isFalse);
    });

    test('toLoading keeps existing data and clears the previous error', () {
      const failed = AsyncState<int>.failure('offline', data: 7);
      final loading = failed.toLoading();

      expect(loading.isLoading, isTrue);
      expect(loading.data, 7, reason: 'a refresh must not blank the screen');
      expect(loading.hasError, isFalse);
    });

    test('toFailure keeps data so content survives a failed refresh', () {
      const loaded = AsyncState<int>.success(7);
      final failed = loaded.toFailure('disk full');

      expect(failed.hasError, isTrue);
      expect(failed.data, 7);
      expect(failed.isSuccess, isFalse);
    });

    test('withData patches the value without touching loading or error', () {
      const loading = AsyncState<int>.loading(data: 1);
      final patched = loading.withData(2);

      expect(patched.data, 2);
      expect(
        patched.isLoading,
        isTrue,
        reason: 'a local patch must not change the screen load state',
      );
    });

    test('toSuccess clears both the loading flag and any error', () {
      const failed = AsyncState<int>.failure('boom');
      final ok = failed.toLoading().toSuccess(3);

      expect(ok.isSuccess, isTrue);
      expect(ok.hasError, isFalse);
      expect(ok.isLoading, isFalse);
    });

    test('equality is by value, so identical states do not rebuild', () {
      expect(
        const AsyncState<int>.success(1),
        const AsyncState<int>.success(1),
      );
      expect(
        const AsyncState<int>.success(1),
        isNot(const AsyncState<int>.success(2)),
      );
    });
  });
}
