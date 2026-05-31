import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/eco_repository_impl.dart';
import '../domain/eco_repository.dart';
import '../domain/eco_summary.dart';
import '../domain/leaderboard_entry.dart';

part 'eco_providers.g.dart';

@Riverpod(keepAlive: true)
EcoRepository ecoRepository(EcoRepositoryRef ref) => EcoRepositoryImpl();

/// Streams the eco contribution of a single user.
@riverpod
Stream<EcoSummary> ecoImpactStream(EcoImpactStreamRef ref, String uid) =>
    ref.watch(ecoRepositoryProvider).watchEcoForUid(uid);

/// Streams the top-20 leaderboard entries ranked by CO₂ saved.
@riverpod
Stream<List<LeaderboardEntry>> leaderboard(LeaderboardRef ref) =>
    ref.watch(ecoRepositoryProvider).watchLeaderboard();
