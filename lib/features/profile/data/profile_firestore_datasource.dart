import 'package:cloud_firestore/cloud_firestore.dart';

import '../../auth/domain/user_role.dart';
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
  }) async {
    final patch = <String, dynamic>{'updatedAt': FieldValue.serverTimestamp()};
    if (displayName != null) patch['displayName'] = displayName;
    if (avatarId != null) patch['avatarId'] = avatarId;
    if (city != null) patch['city'] = city;
    if (bio != null) patch['bio'] = bio;
    if (specialities != null) patch['specialities'] = specialities;
    await _db.collection('users').doc(uid).set(patch, SetOptions(merge: true));
  }
}
