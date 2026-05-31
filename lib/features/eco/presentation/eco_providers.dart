import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/eco_repository_impl.dart';
import '../domain/eco_repository.dart';
import '../domain/eco_summary.dart';
import '../domain/leaderboard_entry.dart';

final ecoRepositoryProvider = Provider<EcoRepository>(
  (_) => EcoRepositoryImpl(),
);

/// Streams the eco contribution of a single user.
///
/// Mirrors the shape of `feedStreamProvider` in `post_providers.dart`:
/// `.autoDispose` so streams unsubscribe with the screen, `.family`
/// keyed by uid so each subscriber gets its own stream.
final ecoImpactStreamProvider = StreamProvider.autoDispose
    .family<EcoSummary, String>((ref, uid) {
      return ref.watch(ecoRepositoryProvider).watchEcoForUid(uid);
    });

/// Streams the top-20 leaderboard entries ranked by CO₂ saved.
final leaderboardProvider = StreamProvider.autoDispose<List<LeaderboardEntry>>(
  (ref) => ref.watch(ecoRepositoryProvider).watchLeaderboard(),
);
