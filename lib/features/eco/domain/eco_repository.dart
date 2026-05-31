import 'eco_summary.dart';
import 'leaderboard_entry.dart';

/// Domain port for eco aggregation.
///
/// Per the eco aggregation plan in `CLAUDE.md`, eco values are
/// derived-on-read from `posts.status == 'done'` — both the customer
/// (`ownerUid`) and the matched mechanic (`matchedMechanicUid`) get
/// credit per completed post. No counters are persisted on `users`.
abstract class EcoRepository {
  /// Streams the eco contribution of [uid]. Errors are swallowed so
  /// the eco card never crashes a profile screen on a transient
  /// Firestore permission / index issue.
  Stream<EcoSummary> watchEcoForUid(String uid);

  /// Streams the top-20 users ranked by CO₂ saved, with display names
  /// resolved from the `users` collection. Errors are swallowed.
  Stream<List<LeaderboardEntry>> watchLeaderboard();
}
