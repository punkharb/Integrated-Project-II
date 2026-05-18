import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/biometric_auth_service.dart';
import '../../../core/services/supabase_photo_upload.dart';
import '../data/post_repository_impl.dart';
import '../domain/post.dart';
import '../domain/post_repository.dart';

final postRepositoryProvider = Provider<PostRepository>(
  (_) => PostRepositoryImpl(),
);

final biometricServiceProvider = Provider<BiometricAuthService>(
  (_) => BiometricAuthService(),
);

final supabasePhotoUploadProvider = Provider<SupabasePhotoUpload>(
  (_) => SupabasePhotoUpload(),
);

final feedFilterProvider = StateProvider<FeedFilter>((_) => const FeedFilter());

final feedStreamProvider = StreamProvider.autoDispose<List<Post>>((ref) {
  final filter = ref.watch(feedFilterProvider);
  return ref.watch(postRepositoryProvider).watchFeed(filter);
});

final postByIdProvider = StreamProvider.autoDispose.family<Post?, String>((
  ref,
  id,
) {
  return ref.watch(postRepositoryProvider).watchPost(id);
});

final myPostsProvider = StreamProvider.autoDispose.family<List<Post>, String>((
  ref,
  uid,
) {
  return ref.watch(postRepositoryProvider).watchMyPosts(uid);
});
