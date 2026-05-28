import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/ai_estimator/domain/estimate.dart';

void main() {
  group('Estimate', () {
    test('stores min/max/confidence', () {
      const e = Estimate(min: 50, max: 200, confidence: 0.8);
      expect(e.min, 50);
      expect(e.max, 200);
      expect(e.confidence, 0.8);
    });

    test('supports const construction', () {
      const a = Estimate(min: 1, max: 2, confidence: 0.9);
      const b = Estimate(min: 1, max: 2, confidence: 0.9);
      expect(identical(a, b), true);
    });
  });
}
