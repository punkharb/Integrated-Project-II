import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'profile.dart';

abstract class ProfileRepository {
  Stream<Profile?> watchProfile(String uid);
  Future<Either<Failure, Unit>> updateProfile({
    required String uid,
    String? displayName,
    String? avatarId,
    String? city,
    String? bio,
    List<String>? specialities,
  });
}
