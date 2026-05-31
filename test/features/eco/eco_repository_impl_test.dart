// EcoRepositoryImpl unit tests.
//
// Verifies that the repository delegates correctly to its datasource for both
// methods, including the new watchLeaderboard() added in the repo-pattern
// refactor. Uses mocktail stubs — no Firestore connection needed.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/eco/data/eco_firestore_datasource.dart';
import 'package:repairapp/features/eco/data/eco_repository_impl.dart';
import 'package:repairapp/features/eco/domain/eco_summary.dart';
import 'package:repairapp/features/eco/domain/leaderboard_entry.dart';

class _MockDs extends Mock implements EcoFirestoreDatasource {}

void main() {
  late _MockDs ds;
  late EcoRepositoryImpl repo;

  setUp(() {
    ds = _MockDs();
    repo = EcoRepositoryImpl(ds: ds);
  });

  group('watchEcoForUid', () {
    test('delegates to datasource', () {
      const summary = EcoSummary(
        itemsSavedCount: 3,
        co2SavedKg: 12.5,
        itemsWeightKg: 4.0,
      );
      when(
        () => ds.watchEcoForUid('uid1'),
      ).thenAnswer((_) => Stream.value(summary));

      final stream = repo.watchEcoForUid('uid1');

      expect(stream, emits(summary));
    });
  });

  group('watchLeaderboard', () {
    test('delegates to datasource', () {
      const entries = [
        LeaderboardEntry(
          uid: 'u1',
          displayName: 'Alice',
          itemsSaved: 5,
          co2SavedKg: 50,
        ),
      ];
      when(
        () => ds.watchLeaderboard(),
      ).thenAnswer((_) => Stream.value(entries));

      final stream = repo.watchLeaderboard();

      expect(stream, emits(entries));
    });

    test('empty list is passed through', () {
      when(
        () => ds.watchLeaderboard(),
      ).thenAnswer((_) => Stream.value(const []));

      expect(repo.watchLeaderboard(), emits(isEmpty));
    });
  });
}
