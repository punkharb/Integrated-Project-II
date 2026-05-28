import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/profile.dart';
import '../domain/profile_repository.dart';
import 'profile_firestore_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({ProfileFirestoreDatasource? ds})
    : _ds = ds ?? ProfileFirestoreDatasource();

  final ProfileFirestoreDatasource _ds;

  @override
  Stream<Profile?> watchProfile(String uid) => _ds.watchProfile(uid);

  @override
  Future<Either<Failure, Unit>> updateProfile({
    required String uid,
    String? displayName,
    String? avatarId,
    String? city,
    String? bio,
    List<String>? specialities,
  }) async {
    try {
      await _ds.update(
        uid: uid,
        displayName: displayName,
        avatarId: avatarId,
        city: city,
        bio: bio,
        specialities: specialities,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
