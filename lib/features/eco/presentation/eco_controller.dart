import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/eco_summary.dart';
import 'eco_providers.dart';

// Re-export the domain model so legacy callers (`import
// '../../eco/presentation/eco_controller.dart'` — see profile_screen,
// badges_screen, repair_details_screen, eco_summary_card) keep
// compiling unchanged after the layering refactor.
export '../domain/eco_summary.dart' show EcoSummary;

/// Kept for legacy callers (leaderboard fallback). Real per-tag values
/// live in [kEcoCo2PerItemKg] / [ecoCo2For].
const double kCo2PerItemKg = 5.0;

/// Streams the eco contribution of a single user. Now a thin alias
/// over [ecoImpactStreamProvider] (which lives in `eco_providers.dart`
/// and consumes `EcoRepository`). Kept under its old name so the four
/// existing call sites — `profile_screen`, `badges_screen`,
/// `eco_summary_card`, `repair_details_screen` — don't have to change.
final ecoForUidProvider = StreamProvider.autoDispose.family<EcoSummary, String>(
  (ref, uid) => ref.watch(ecoRepositoryProvider).watchEcoForUid(uid),
);
