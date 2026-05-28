import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/profile/domain/profile.dart';

void main() {
  group('Profile', () {
    test('defaults avgRating/ratingCount/specialities', () {
      const p = Profile(
        uid: 'u',
        displayName: 'A',
        email: 'a@b.com',
        avatarId: 'food',
        city: 'BKK',
        bio: '',
        role: UserRole.customer,
      );
      expect(p.avgRating, 0);
      expect(p.ratingCount, 0);
      expect(p.specialities, isEmpty);
    });

    test('stores every field when provided', () {
      const p = Profile(
        uid: 'u',
        displayName: 'A',
        email: 'a@b.com',
        avatarId: 'cat',
        city: 'BKK',
        bio: 'pro mechanic',
        role: UserRole.mechanic,
        avgRating: 4.8,
        ratingCount: 25,
        specialities: ['phone', 'laptop'],
      );
      expect(p.role, UserRole.mechanic);
      expect(p.avgRating, 4.8);
      expect(p.ratingCount, 25);
      expect(p.specialities, ['phone', 'laptop']);
    });
  });
}
