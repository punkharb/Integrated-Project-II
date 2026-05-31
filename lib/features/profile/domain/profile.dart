import '../../auth/domain/user_role.dart';

class Profile {
  final String uid;
  final String displayName;
  final String email;
  final String avatarId;
  final String city;
  final String bio;
  final UserRole role;
  final double avgRating;
  final int ratingCount;
  final List<String> specialities;

  /// Privacy preferences — control what other users see on this profile.
  /// Default to visible (true) so existing accounts behave unchanged.
  final bool showHistory;
  final bool showDealsCount;
  final bool showBadges;

  const Profile({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.avatarId,
    required this.city,
    required this.bio,
    required this.role,
    this.avgRating = 0,
    this.ratingCount = 0,
    this.specialities = const [],
    this.showHistory = true,
    this.showDealsCount = true,
    this.showBadges = true,
  });
}
