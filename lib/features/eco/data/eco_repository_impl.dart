import '../domain/eco_repository.dart';
import '../domain/eco_summary.dart';
import '../domain/leaderboard_entry.dart';
import 'eco_firestore_datasource.dart';

/// [EcoRepository] backed by [EcoFirestoreDatasource].
///
/// `watchEcoForUid` returns a raw `Stream<EcoSummary>` rather than an
/// `Either<Failure, _>` because the datasource already swallows
/// permission / index errors (eco is best-effort UI — never crash a
/// profile screen on transient Firestore failures).
class EcoRepositoryImpl implements EcoRepository {
  EcoRepositoryImpl({EcoFirestoreDatasource? ds})
    : _ds = ds ?? EcoFirestoreDatasource();

  final EcoFirestoreDatasource _ds;

  @override
  Stream<EcoSummary> watchEcoForUid(String uid) => _ds.watchEcoForUid(uid);

  @override
  Stream<List<LeaderboardEntry>> watchLeaderboard() => _ds.watchLeaderboard();
}
