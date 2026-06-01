import 'package:dartz/dartz.dart';

import '../../../core/errors/error_messages.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import '../domain/post.dart';
import '../domain/post_repository.dart';
import '../domain/post_status.dart';
import 'post_firestore_datasource.dart';

class PostRepositoryImpl implements PostRepository {
  PostRepositoryImpl({PostFirestoreDatasource? ds, FirebaseAuth? auth})
    : _ds = ds ?? PostFirestoreDatasource(),
      _auth = auth ?? FirebaseAuth.instance;

  final PostFirestoreDatasource _ds;
  final FirebaseAuth _auth;

  @override
  Stream<List<Post>> watchFeed(FeedFilter filter) => _ds.watchFeed(filter);

  @override
  Stream<List<Post>> watchMyPosts(String ownerUid) =>
      _ds.watchMyPosts(ownerUid);

  @override
  Stream<List<Post>> watchCompletedDeals(String uid) =>
      _ds.watchCompletedDeals(uid);

  @override
  Stream<Post?> watchPost(String id) => _ds.watchPost(id);

  @override
  Future<Either<Failure, Post>> createPost(NewPostDraft draft) async {
    try {
      final uid = _auth.currentUser?.uid;
      if (uid == null) return const Left(Failure('Not authenticated'));
      final post = await _ds.create(ownerUid: uid, draft: draft);
      return Right(post);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> updateStatus(String id, PostStatus next) async {
    try {
      await _ds.updateStatus(id, next);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> acceptAndCreateJob({
    required String postId,
    required String mechanicUid,
    required String customerUid,
    required String title,
    required double agreedPrice,
  }) async {
    try {
      await _ds.acceptAndCreateJob(
        postId: postId,
        mechanicUid: mechanicUid,
        customerUid: customerUid,
        title: title,
        agreedPrice: agreedPrice,
      );
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> attachPhotos(
    String postId,
    List<String> urls,
  ) async {
    try {
      await _ds.attachPhotos(postId, urls);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> updatePost(
    String postId,
    NewPostDraft draft,
  ) async {
    try {
      await _ds.update(postId, draft);
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
