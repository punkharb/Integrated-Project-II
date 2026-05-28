import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';

void main() {
  group('Failure', () {
    test('stores message and supports const construction', () {
      const f = Failure('boom');
      expect(f.message, 'boom');
    });
  });

  group('AppUser', () {
    test('honors all constructor defaults', () {
      const u = AppUser(uid: 'u1', email: 'a@b.com', role: UserRole.customer);
      expect(u.displayName, '');
      expect(u.avatarId, 'food');
      expect(u.city, '');
      expect(u.bio, '');
    });

    test('copyWith overrides only provided fields', () {
      const base = AppUser(
        uid: 'u1',
        email: 'a@b.com',
        role: UserRole.customer,
        displayName: 'A',
        avatarId: 'food',
        city: 'BKK',
        bio: 'hello',
      );
      final next = base.copyWith(role: UserRole.mechanic, city: 'Phuket');
      expect(next.uid, 'u1');
      expect(next.email, 'a@b.com');
      expect(next.role, UserRole.mechanic);
      expect(next.displayName, 'A');
      expect(next.city, 'Phuket');
      expect(next.bio, 'hello');
    });

    test('copyWith with no args returns equal-valued copy', () {
      const base = AppUser(
        uid: 'u1',
        email: 'a@b.com',
        role: UserRole.mechanic,
        displayName: 'A',
        avatarId: 'cat',
        city: 'BKK',
        bio: 'hello',
      );
      final next = base.copyWith();
      expect(next.uid, base.uid);
      expect(next.email, base.email);
      expect(next.role, base.role);
      expect(next.displayName, base.displayName);
      expect(next.avatarId, base.avatarId);
      expect(next.city, base.city);
      expect(next.bio, base.bio);
    });
  });

  group('SignupRequest', () {
    test('defaults specialities to empty', () {
      const r = SignupRequest(
        email: 'a@b.com',
        password: 'secret123',
        displayName: 'A',
        avatarId: 'food',
        city: 'BKK',
        bio: '',
        role: UserRole.customer,
      );
      expect(r.specialities, isEmpty);
    });

    test('stores specialities when provided', () {
      const r = SignupRequest(
        email: 'a@b.com',
        password: 'secret123',
        displayName: 'A',
        avatarId: 'food',
        city: 'BKK',
        bio: 'pro',
        role: UserRole.mechanic,
        specialities: ['phone', 'laptop'],
      );
      expect(r.specialities, ['phone', 'laptop']);
      expect(r.role, UserRole.mechanic);
    });
  });
}
