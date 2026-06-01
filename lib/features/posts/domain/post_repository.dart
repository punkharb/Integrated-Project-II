import 'package:dartz/dartz.dart';

import '../../auth/domain/auth_repository.dart' show Failure;
import 'post.dart';
import 'post_status.dart';

class FeedFilter {
  final PostCategory? category;
  final String? city;
  final PostStatus? status;
  const FeedFilter({this.category, this.city, this.status = PostStatus.open});
}

class NewPostDraft {
  final String title;
  final String description;
  final PostCategory category;
  final String tagId;
  final List<String> photos;
  final double priceMin;
  final double priceMax;
  final String city;
  const NewPostDraft({
    required this.title,
    required this.description,
    required this.category,
    required this.tagId,
    required this.photos,
    required this.priceMin,
    required this.priceMax,
    required this.city,
  });
}

abstract class PostRepository {
  Stream<List<Post>> watchFeed(FeedFilter filter);
  Stream<List<Post>> watchMyPosts(String ownerUid);
  Stream<List<Post>> watchCompletedDeals(String uid);
  Stream<Post?> watchPost(String id);
  Future<Either<Failure, Post>> createPost(NewPostDraft draft);
  Future<Either<Failure, Unit>> updateStatus(String id, PostStatus next);
  Future<Either<Failure, Unit>> acceptAndCreateJob({
    required String postId,
    required String mechanicUid,
    required String customerUid,
    required String title,
    required double agreedPrice,
  });
  Future<Either<Failure, Unit>> attachPhotos(String postId, List<String> urls);
  Future<Either<Failure, Unit>> updatePost(String postId, NewPostDraft draft);
}
