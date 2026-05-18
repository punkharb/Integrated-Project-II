import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/profile_repository_impl.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

final profileRepositoryProvider = Provider<ProfileRepository>(
  (_) => ProfileRepositoryImpl(),
);

final profileByUidProvider = StreamProvider.autoDispose
    .family<Profile?, String>((ref, uid) {
      return ref.watch(profileRepositoryProvider).watchProfile(uid);
    });
