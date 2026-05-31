import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/profile_repository_impl.dart';
import '../domain/portfolio_item.dart';
import '../domain/profile.dart';
import '../domain/profile_repository.dart';

part 'profile_providers.g.dart';

@Riverpod(keepAlive: true)
ProfileRepository profileRepository(ProfileRepositoryRef ref) =>
    ProfileRepositoryImpl();

@riverpod
Stream<Profile?> profileByUid(ProfileByUidRef ref, String uid) =>
    ref.watch(profileRepositoryProvider).watchProfile(uid);

@riverpod
Stream<List<PortfolioItem>> portfolio(PortfolioRef ref, String uid) =>
    ref.watch(profileRepositoryProvider).watchPortfolio(uid);
