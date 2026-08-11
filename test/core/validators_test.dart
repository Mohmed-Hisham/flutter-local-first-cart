import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/utils/validators.dart';
import 'package:local_first_cart/features/cart/domain/cart.dart';

void main() {
  group('Validators.quantity', () {
    test('accepts a quantity within stock', () {
      expect(Validators.quantity('3', knownStock: 5), isNull);
    });

    test('rejects blank input', () {
      expect(Validators.quantity(null, knownStock: 5), isNotNull);
      expect(Validators.quantity('  ', knownStock: 5), isNotNull);
    });

    test('rejects non-numeric input', () {
      expect(Validators.quantity('two', knownStock: 5), isNotNull);
    });

    test('rejects zero and negatives', () {
      expect(Validators.quantity('0', knownStock: 5), isNotNull);
      expect(Validators.quantity('-1', knownStock: 5), isNotNull);
    });

    test('rejects more than the stock the client knows about', () {
      expect(Validators.quantity('6', knownStock: 5), contains('5 in stock'));
    });

    test('has a dedicated message when nothing is in stock', () {
      expect(Validators.quantity('1', knownStock: 0), contains('out of stock'));
    });

    test('enforces the domain ceiling, not a copy of it', () {
      // Stock is plentiful, so only Cart.maxQuantityPerLine can reject this.
      final tooMany = Cart.maxQuantityPerLine + 1;
      expect(
        Validators.quantity('$tooMany', knownStock: 10000),
        contains('${Cart.maxQuantityPerLine}'),
      );
      expect(
        Validators.quantity('${Cart.maxQuantityPerLine}', knownStock: 10000),
        isNull,
      );
    });
  });
}
