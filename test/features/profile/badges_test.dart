import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/profile/domain/badges.dart';

BadgeEvaluationCtx _ctx({
  int items = 0,
  double co2 = 0,
  double rating = 0,
  int ratings = 0,
  UserRole role = UserRole.customer,
  int spec = 0,
  bool hasBio = false,
  bool hasDisplayName = false,
  bool hasEmail = false,
}) => BadgeEvaluationCtx(
  itemsSaved: items,
  co2SavedKg: co2,
  avgRating: rating,
  ratingCount: ratings,
  role: role,
  specialityCount: spec,
  hasBio: hasBio,
  hasDisplayName: hasDisplayName,
  hasEmail: hasEmail,
);

void main() {
  group('BadgeEvaluationCtx', () {
    test('stores every field', () {
      final c = _ctx(
        items: 5,
        co2: 100,
        rating: 4.5,
        ratings: 10,
        role: UserRole.mechanic,
        spec: 3,
        hasBio: true,
        hasDisplayName: true,
        hasEmail: true,
      );
      expect(c.itemsSaved, 5);
      expect(c.co2SavedKg, 100);
      expect(c.avgRating, 4.5);
      expect(c.ratingCount, 10);
      expect(c.role, UserRole.mechanic);
      expect(c.specialityCount, 3);
      expect(c.hasBio, true);
      expect(c.hasDisplayName, true);
      expect(c.hasEmail, true);
    });
  });

  group('kAllBadges + kAllBadgesByRarity', () {
    test('every badge has non-empty id/label/emoji and unique id', () {
      final ids = <String>{};
      for (final b in kAllBadges) {
        expect(b.id, isNotEmpty);
        expect(b.label, isNotEmpty);
        expect(b.emoji, isNotEmpty);
        expect(b.description, isNotEmpty);
        expect(ids.add(b.id), true, reason: 'duplicate id: ${b.id}');
      }
    });

    test('rarity ordering: legendary before rare before common', () {
      int rank(BadgeTier t) => switch (t) {
        BadgeTier.legendary => 0,
        BadgeTier.rare => 1,
        BadgeTier.common => 2,
      };
      for (var i = 1; i < kAllBadgesByRarity.length; i++) {
        expect(
          rank(kAllBadgesByRarity[i - 1].tier) <=
              rank(kAllBadgesByRarity[i].tier),
          true,
          reason: 'rarity break between $i-1 and $i',
        );
      }
    });
  });

  group('unlockedBadges', () {
    test('zero context unlocks nothing for customer', () {
      final list = unlockedBadges(_ctx());
      expect(list, isEmpty);
    });

    test('1 item unlocks Early Adopter', () {
      final list = unlockedBadges(_ctx(items: 1));
      expect(list.any((b) => b.id == 'early_adopter'), true);
    });

    test('100 items + 4.7 rating unlocks Diamond Hand and Refix Royalty', () {
      final list = unlockedBadges(
        _ctx(items: 100, rating: 4.7, ratings: 0, hasDisplayName: true),
      );
      final ids = list.map((b) => b.id).toSet();
      expect(ids.contains('diamond_hand'), true);
      expect(ids.contains('refix_royalty'), true);
      expect(ids.contains('power_user'), true);
    });

    test('mechanic with 5 specialities unlocks Master Craftsman', () {
      final list = unlockedBadges(
        _ctx(role: UserRole.mechanic, spec: 5),
      );
      final ids = list.map((b) => b.id).toSet();
      expect(ids.contains('master_craftsman'), true);
      expect(ids.contains('specialist'), true);
      expect(ids.contains('toolbox'), true);
      expect(ids.contains('tinkerer'), true);
    });

    test('customer never gets mechanic-only badges', () {
      final list = unlockedBadges(_ctx(role: UserRole.customer, spec: 5));
      final ids = list.map((b) => b.id).toSet();
      expect(ids.contains('tinkerer'), false);
      expect(ids.contains('specialist'), false);
    });

    test('hasBio + hasDisplayName + hasEmail unlock identity badges', () {
      final list = unlockedBadges(
        _ctx(hasBio: true, hasDisplayName: true, hasEmail: true),
      );
      final ids = list.map((b) => b.id).toSet();
      expect(ids.contains('storyteller'), true);
      expect(ids.contains('identified'), true);
    });

    test('4.9 rating with 50+ reviews unlocks Champion', () {
      final list = unlockedBadges(_ctx(rating: 4.9, ratings: 50));
      expect(list.any((b) => b.id == 'champion'), true);
    });
  });
}
