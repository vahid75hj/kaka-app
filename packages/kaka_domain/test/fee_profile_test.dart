import 'package:kaka_domain/kaka_domain.dart';
import 'package:test/test.dart';

void main() {
  test('fee profile percent parsing, formatting and suggestion', () {
    expect(FeeProfile.parsePercent(''), isNull);
    expect(FeeProfile.parsePercent('0.25'), 2500);
    expect(FeeProfile.parsePercent('۰٫۳۷۱۲'), 3712);
    expect(() => FeeProfile.parsePercent('0.12345'), throwsFormatException);
    expect(() => FeeProfile.parsePercent('101'), throwsFormatException);
    expect(FeeProfile.formatPercent(3712), '0.3712');
    expect(FeeProfile.formatPercent(null), '');
    // 60,000.00 × 0.3712% = 222.72 → in cents
    expect(FeeProfile.feeFor(6000000, 3712), 22272);
    expect(FeeProfile.feeFor(1, 5000), 0, reason: 'a fraction of a minor unit rounds away');
    expect(FeeProfile.feeFor(100, null), isNull);
    expect(FeeProfile.feeFor(0, 2500), isNull);
  });
}
