import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../core/services/biometric_auth_service.dart';
import '../../../core/services/supabase_photo_upload.dart';
import '../data/post_repository_impl.dart';
import '../domain/post.dart';
import '../domain/post_repository.dart';

part 'post_providers.g.dart';

@Riverpod(keepAlive: true)
PostRepository postRepository(Ref ref) => PostRepositoryImpl();

@Riverpod(keepAlive: true)
BiometricAuthService biometricService(Ref ref) => BiometricAuthService();

@Riverpod(keepAlive: true)
SupabasePhotoUpload supabasePhotoUpload(Ref ref) => SupabasePhotoUpload();

// Hand-written StateProvider (kept un-generated): riverpod_generator has no
// equivalent that exposes an externally-settable `.state`, so leaving it as a
// StateProvider keeps `ref.read(feedFilterProvider.notifier).state = ...`
// available for future filter-mutation call sites. Codegen and manual
// providers coexist fine.
final feedFilterProvider = StateProvider<FeedFilter>((_) => const FeedFilter());

@riverpod
Stream<List<Post>> feedStream(Ref ref) {
  final filter = ref.watch(feedFilterProvider);
  return ref.watch(postRepositoryProvider).watchFeed(filter);
}

@riverpod
Stream<Post?> postById(Ref ref, String id) {
  return ref.watch(postRepositoryProvider).watchPost(id);
}

@riverpod
Stream<List<Post>> myPosts(Ref ref, String uid) {
  return ref.watch(postRepositoryProvider).watchMyPosts(uid);
}

@riverpod
Stream<List<Post>> completedDeals(Ref ref, String uid) {
  return ref.watch(postRepositoryProvider).watchCompletedDeals(uid);
}
