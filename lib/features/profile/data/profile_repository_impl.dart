import 'dart:typed_data';

import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';
import '../../../core/services/supabase_photo_upload.dart';
import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/portfolio_item.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';
import 'profile_firestore_datasource.dart';

class ProfileRepositoryImpl implements ProfileRepository {
  ProfileRepositoryImpl({
    ProfileFirestoreDatasource? ds,
    SupabasePhotoUpload? uploader,
  }) : _ds = ds ?? ProfileFirestoreDatasource(),
       _uploader = uploader ?? SupabasePhotoUpload();

  final ProfileFirestoreDatasource _ds;
  final SupabasePhotoUpload _uploader;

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
    bool? showHistory,
    bool? showDealsCount,
    bool? showBadges,
  }) async {
    try {
      await _ds.update(
        uid: uid,
        displayName: displayName,
        avatarId: avatarId,
        city: city,
        bio: bio,
        specialities: specialities,
        showHistory: showHistory,
        showDealsCount: showDealsCount,
        showBadges: showBadges,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Stream<List<PortfolioItem>> watchPortfolio(String uid) =>
      _ds.watchPortfolio(uid);

  @override
  Future<Either<Failure, Unit>> addPortfolioItem({
    required String uid,
    required Uint8List bytes,
  }) async {
    try {
      final filename = '${DateTime.now().millisecondsSinceEpoch}.jpg';
      final url = await _uploader.uploadPortfolioPhoto(
        uid: uid,
        filename: filename,
        bytes: bytes,
      );
      await _ds.addPortfolioItem(uid: uid, photoUrl: url);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> deletePortfolioItem({
    required String uid,
    required String itemId,
  }) async {
    try {
      await _ds.deletePortfolioItem(uid: uid, itemId: itemId);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
