import 'package:flutter_test/flutter_test.dart';
import 'package:qelvori/features/auth/presentation/mascot/fox_mascot.dart';

void main() {
  test('a calm Vori has open eyes', () {
    expect(FoxLayout.lidFor(0), 0);
  });

  test('a happy Vori lowers the lids only a little, so Vori does not look sleepy', () {
    expect(FoxLayout.lidFor(1), FoxLayout.happyLid);
    expect(FoxLayout.lidFor(1), lessThanOrEqualTo(0.3));
    expect(FoxLayout.lidFor(0.5), closeTo(FoxLayout.happyLid / 2, 1e-9));
  });

  test('a sad Vori lowers them a bit more', () {
    expect(FoxLayout.lidFor(-1), FoxLayout.sadLid);
    // beyond the range, nothing changes
    expect(FoxLayout.lidFor(-3), FoxLayout.sadLid);
    expect(FoxLayout.lidFor(3), FoxLayout.happyLid);
  });
}
