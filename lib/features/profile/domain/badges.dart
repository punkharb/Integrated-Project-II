import '../../auth/domain/user_role.dart';

enum BadgeTier { common, rare, legendary }

class BadgeEvaluationCtx {
  const BadgeEvaluationCtx({
    required this.itemsSaved,
    required this.co2SavedKg,
    required this.avgRating,
    required this.ratingCount,
    required this.role,
    required this.specialityCount,
    required this.hasBio,
    required this.hasDisplayName,
    required this.hasEmail,
  });

  final int itemsSaved;
  final double co2SavedKg;
  final double avgRating;
  final int ratingCount;
  final UserRole role;
  final int specialityCount;
  final bool hasBio;
  final bool hasDisplayName;
  final bool hasEmail;
}

class BadgeDef {
  const BadgeDef({
    required this.id,
    required this.emoji,
    required this.label,
    required this.description,
    required this.tier,
    required this.unlockedBy,
    this.mechanicOnly = false,
  });

  final String id;
  final String emoji;
  final String label;
  final String description;
  final BadgeTier tier;
  final bool Function(BadgeEvaluationCtx) unlockedBy;
  final bool mechanicOnly;
}

final List<BadgeDef> kAllBadges = [
  BadgeDef(
    id: 'early_adopter',
    emoji: '🌱',
    label: 'Early Adopter',
    description: 'Save your first item',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.itemsSaved >= 1,
  ),
  BadgeDef(
    id: 'first_spark',
    emoji: '🔥',
    label: 'First Spark',
    description: 'Save 5 items',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.itemsSaved >= 5,
  ),
  BadgeDef(
    id: 'eco_warrior',
    emoji: '♻️',
    label: 'Eco Warrior',
    description: 'Save 100 kg CO₂e',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.co2SavedKg >= 100,
  ),
  BadgeDef(
    id: 'planet_saver',
    emoji: '🌍',
    label: 'Planet Saver',
    description: 'Save 500 kg CO₂e',
    tier: BadgeTier.rare,
    unlockedBy: (c) => c.co2SavedKg >= 500,
  ),
  BadgeDef(
    id: 'forest_guardian',
    emoji: '🌳',
    label: 'Forest Guardian',
    description: 'Save 1,000 kg CO₂e',
    tier: BadgeTier.rare,
    unlockedBy: (c) => c.co2SavedKg >= 1000,
  ),
  BadgeDef(
    id: 'power_user',
    emoji: '🚀',
    label: 'Power User',
    description: 'Save 25 items',
    tier: BadgeTier.rare,
    unlockedBy: (c) => c.itemsSaved >= 25,
  ),
  BadgeDef(
    id: 'diamond_hand',
    emoji: '💎',
    label: 'Diamond Hand',
    description: 'Save 100 items',
    tier: BadgeTier.legendary,
    unlockedBy: (c) => c.itemsSaved >= 100,
  ),
  BadgeDef(
    id: 'helper',
    emoji: '🤝',
    label: 'Helper',
    description: '4.5★ with 5+ reviews',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.avgRating >= 4.5 && c.ratingCount >= 5,
  ),
  BadgeDef(
    id: 'top_rated',
    emoji: '⭐',
    label: 'Top Rated',
    description: '4.8★ with 20+ reviews',
    tier: BadgeTier.rare,
    unlockedBy: (c) => c.avgRating >= 4.8 && c.ratingCount >= 20,
  ),
  BadgeDef(
    id: 'champion',
    emoji: '🏆',
    label: 'Champion',
    description: '4.9★ with 50+ reviews',
    tier: BadgeTier.legendary,
    unlockedBy: (c) => c.avgRating >= 4.9 && c.ratingCount >= 50,
  ),
  BadgeDef(
    id: 'tinkerer',
    emoji: '🔧',
    label: 'Tinkerer',
    description: 'Sign up as mechanic',
    tier: BadgeTier.common,
    mechanicOnly: true,
    unlockedBy: (c) => c.role == UserRole.mechanic,
  ),
  BadgeDef(
    id: 'specialist',
    emoji: '🛠',
    label: 'Specialist',
    description: 'Pick 3 specialities',
    tier: BadgeTier.rare,
    mechanicOnly: true,
    unlockedBy: (c) =>
        c.role == UserRole.mechanic && c.specialityCount >= 3,
  ),
  BadgeDef(
    id: 'master_craftsman',
    emoji: '🏅',
    label: 'Master Craftsman',
    description: 'Pick 5 specialities',
    tier: BadgeTier.legendary,
    mechanicOnly: true,
    unlockedBy: (c) =>
        c.role == UserRole.mechanic && c.specialityCount >= 5,
  ),
  BadgeDef(
    id: 'storyteller',
    emoji: '📝',
    label: 'Storyteller',
    description: 'Write a profile bio',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.hasBio,
  ),
  BadgeDef(
    id: 'identified',
    emoji: '🪪',
    label: 'Identified',
    description: 'Name + email set',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.hasDisplayName && c.hasEmail,
  ),
  BadgeDef(
    id: 'rising_star',
    emoji: '🌟',
    label: 'Rising Star',
    description: '3 items + 4.0★',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.itemsSaved >= 3 && c.avgRating >= 4.0,
  ),
  BadgeDef(
    id: 'speed_runner',
    emoji: '⚡',
    label: 'Speed Runner',
    description: 'Save 10 items',
    tier: BadgeTier.common,
    unlockedBy: (c) => c.itemsSaved >= 10,
  ),
  BadgeDef(
    id: 'toolbox',
    emoji: '🧰',
    label: 'Toolbox',
    description: 'Pick a speciality',
    tier: BadgeTier.common,
    mechanicOnly: true,
    unlockedBy: (c) =>
        c.role == UserRole.mechanic && c.specialityCount >= 1,
  ),
  BadgeDef(
    id: 'pro_repairer',
    emoji: '🦾',
    label: 'Pro Repairer',
    description: 'Mechanic + 10 items',
    tier: BadgeTier.rare,
    mechanicOnly: true,
    unlockedBy: (c) =>
        c.role == UserRole.mechanic && c.itemsSaved >= 10,
  ),
  BadgeDef(
    id: 'refix_royalty',
    emoji: '👑',
    label: 'Refix Royalty',
    description: '50 items + 4.7★',
    tier: BadgeTier.legendary,
    unlockedBy: (c) => c.itemsSaved >= 50 && c.avgRating >= 4.7,
  ),
];

/// Tier sort key — legendary first, rare next, common last.
int _tierRank(BadgeTier t) => switch (t) {
      BadgeTier.legendary => 0,
      BadgeTier.rare => 1,
      BadgeTier.common => 2,
    };

/// All badges sorted by tier (rarest first). Stable: badges within the
/// same tier keep their declared order.
List<BadgeDef> kAllBadgesByRarity =
    [...kAllBadges]..sort((a, b) => _tierRank(a.tier) - _tierRank(b.tier));

List<BadgeDef> unlockedBadges(BadgeEvaluationCtx ctx) =>
    kAllBadgesByRarity.where((b) => b.unlockedBy(ctx)).toList(growable: false);
