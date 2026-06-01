import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/domain/user_role.dart';
import '../domain/portfolio_item.dart';
import '../domain/profile.dart';

class ProfileFirestoreDatasource {
  ProfileFirestoreDatasource({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  Stream<Profile?> watchProfile(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((d) {
          final data = d.data();
          if (data == null) return null;
          return Profile(
            uid: uid,
            displayName: data['displayName'] as String? ?? '',
            email: data['email'] as String? ?? '',
            avatarId: data['avatarId'] as String? ?? 'food',
            city: data['city'] as String? ?? '',
            bio: data['bio'] as String? ?? '',
            role: UserRole.fromId(data['role'] as String?),
            avgRating: (data['avgRating'] as num?)?.toDouble() ?? 0,
            ratingCount: (data['ratingCount'] as num?)?.toInt() ?? 0,
            specialities:
                (data['specialities'] as List?)?.cast<String>() ?? const [],
            showHistory: data['showHistory'] as bool? ?? true,
            showDealsCount: data['showDealsCount'] as bool? ?? true,
            showBadges: data['showBadges'] as bool? ?? true,
          );
        })
        .handleError((_) {});
  }

  Future<void> update({
    required String uid,
    String? displayName,
    String? avatarId,
    String? city,
    String? bio,
    List<String>? specialities,
    bool? showHistory,
    bool? showDealsCount,
    bool? showBadges,
  }) async {
    final patch = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (displayName != null) patch['displayName'] = displayName;
    if (avatarId != null) patch['avatarId'] = avatarId;
    if (city != null) patch['city'] = city;
    if (bio != null) patch['bio'] = bio;
    if (specialities != null) patch['specialities'] = specialities;
    if (showHistory != null) patch['showHistory'] = showHistory;
    if (showDealsCount != null) patch['showDealsCount'] = showDealsCount;
    if (showBadges != null) patch['showBadges'] = showBadges;
    await _db.collection('users').doc(uid).set(patch, SetOptions(merge: true));
  }

  Stream<List<PortfolioItem>> watchPortfolio(String uid) {
    return _db
        .collection('users')
        .doc(uid)
        .collection('portfolio')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (s) => s.docs.map((d) {
            final data = d.data();
            final ts = data['createdAt'];
            final createdAt = ts is Timestamp
                ? ts.toDate()
                : DateTime.fromMillisecondsSinceEpoch(0);
            return PortfolioItem(
              id: d.id,
              photoUrl: data['photoUrl'] as String? ?? '',
              createdAt: createdAt,
            );
          }).toList(),
        )
        .handleError((_) {});
  }

  Future<String> addPortfolioItem({
    required String uid,
    required String photoUrl,
  }) async {
    final ref = _db.collection('users').doc(uid).collection('portfolio').doc();
    await ref.set(<String, dynamic>{
      'photoUrl': photoUrl,
      'createdAt': FieldValue.serverTimestamp(),
    });
    return ref.id;
  }

  Future<void> deletePortfolioItem({
    required String uid,
    required String itemId,
  }) async {
    await _db
        .collection('users')
        .doc(uid)
        .collection('portfolio')
        .doc(itemId)
        .delete();
  }
}
