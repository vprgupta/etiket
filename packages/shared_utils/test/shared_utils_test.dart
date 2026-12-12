import 'package:shared_utils/shared_utils.dart';
import 'package:test/test.dart';

void main() {
  test('RsFormatters formats NPR currency and duration cleanly', () {
    expect(RsFormatters.currency(1600), 'NPR 1,600');
    expect(RsFormatters.currency(1600.5), 'NPR 1,600.50');
    expect(RsFormatters.currency(24.5, currencyCode: 'USD'), '\$24.50');
    expect(RsFormatters.durationMinutes(135), '2h 15m');
    expect(RsFormatters.countdown(const Duration(minutes: 9, seconds: 5)), '09:05');
  });

  test('RsValidators validates email and password', () {
    expect(RsValidators.email('bad-email'), isNotNull);
    expect(RsValidators.email('traveler@rideseat.app'), isNull);
    expect(RsValidators.password('123'), isNotNull);
    expect(RsValidators.password('ValidPass123'), isNull);
  });
}
