import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'portfolio_item.dart';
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
    bool? showHistory,
    bool? showDealsCount,
    bool? showBadges,
  });
  Stream<List<PortfolioItem>> watchPortfolio(String uid);
  Future<Either<Failure, Unit>> addPortfolioItem({
    required String uid,
    required Uint8List bytes,
  });
  Future<Either<Failure, Unit>> deletePortfolioItem({
    required String uid,
    required String itemId,
  });
}
