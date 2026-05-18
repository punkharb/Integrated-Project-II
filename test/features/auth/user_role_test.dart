import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';

void main() {
  group('UserRole', () {
    test('round-trips via id', () {
      for (final r in UserRole.values) {
        expect(UserRole.fromId(r.id), r);
      }
    });

    test('fromId defaults to customer on null/unknown', () {
      expect(UserRole.fromId(null), UserRole.customer);
      expect(UserRole.fromId('alien'), UserRole.customer);
    });
  });
}
