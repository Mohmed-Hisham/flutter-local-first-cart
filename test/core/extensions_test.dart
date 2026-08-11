import 'package:flutter_test/flutter_test.dart';
import 'package:local_first_cart/core/utils/extensions.dart';

void main() {
  group('DateTimeX.orderTimestamp', () {
    test('is zero-padded and sortable', () {
      expect(DateTime(2026, 3, 5, 9, 7).orderTimestamp, '2026-03-05 09:07');
    });

    test('uses a 24-hour clock', () {
      expect(DateTime(2026, 12, 31, 21, 30).orderTimestamp, '2026-12-31 21:30');
    });
  });
}
