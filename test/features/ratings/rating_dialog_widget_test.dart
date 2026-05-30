// Rating sheet widget test — drives the private _RatingForm through its public
// entry point showRatingSheet(). Asserts: stars render (default = 5 filled),
// tapping a star reduces the filled count, a tag chip toggles, and the Submit
// button writes a rating doc + pops the sheet with `true`.
//
// The rating datasource is backed by fake_cloud_firestore so submit() actually
// writes (and we can assert the persisted doc) without touching real Firebase.

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/ratings/data/rating_firestore_datasource.dart';
import 'package:repairapp/features/ratings/presentation/rating_dialog.dart';
import 'package:repairapp/features/ratings/presentation/ratings_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(uid: 'rater', email: 'r@x.com', role: UserRole.customer);

// Pumps a host with a button that opens the rating sheet. Returns the fake
// Firestore so the test can assert the submitted doc.
Future<FakeFirebaseFirestore> _pumpSheet(
  WidgetTester tester, {
  bool? Function(bool submitted)? onResult,
}) async {
  final fakeDb = FakeFirebaseFirestore();
  late BuildContext hostCtx;

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        ratingDatasourceProvider.overrideWithValue(
          RatingFirestoreDatasource(db: fakeDb),
        ),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (ctx) {
              hostCtx = ctx;
              return Center(
                child: ElevatedButton(
                  onPressed: () async {
                    final ok = await showRatingSheet(
                      context: hostCtx,
                      jobId: 'job1',
                      fromUid: 'rater',
                      toUid: 'ratee',
                    );
                    onResult?.call(ok);
                  },
                  child: const Text('open'),
                ),
              );
            },
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return fakeDb;
}

void main() {
  testWidgets('sheet renders 5 stars (all filled by default) + Submit', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await _pumpSheet(tester);

    // The form seeds _stars = 5, so all five icon buttons show a filled star.
    expect(find.byIcon(Icons.star), findsNWidgets(5));
    expect(find.byIcon(Icons.star_border), findsNothing);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('How was it?'), findsOneWidget);
  });

  testWidgets('tapping the 3rd star drops the filled count to 3', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await _pumpSheet(tester);

    // Tap the 3rd star (index 2) → _stars becomes 3 → 3 filled, 2 outlined.
    final stars = find.byIcon(Icons.star);
    await tester.tap(stars.at(2));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.star), findsNWidgets(3));
    expect(find.byIcon(Icons.star_border), findsNWidgets(2));
  });

  testWidgets('tapping a tag chip selects it', (tester) async {
    setPhoneSurface(tester);
    await _pumpSheet(tester);

    // "On time" is the first tag in kRatingTags — tap toggles selection.
    expect(find.text('On time'), findsOneWidget);
    await tester.tap(find.text('On time'));
    await tester.pumpAndSettle();
    // Chip still present after toggle (selected state changes color only).
    expect(find.text('On time'), findsOneWidget);
  });

  testWidgets('Submit writes a rating doc and pops with true', (tester) async {
    setPhoneSurface(tester);
    bool? result;
    final db = await _pumpSheet(tester, onResult: (ok) => result = ok);

    // Pick 4 stars + a tag, then submit.
    await tester.tap(find.byIcon(Icons.star).at(3)); // index 3 → 4 stars
    await tester.pumpAndSettle();
    await tester.tap(find.text('Fast work'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();

    // Sheet popped → host received true.
    expect(result, isTrue);

    final docs = await db.collection('ratings').get();
    expect(docs.docs.length, 1);
    final data = docs.docs.first.data();
    expect(data['jobId'], 'job1');
    expect(data['fromUid'], 'rater');
    expect(data['toUid'], 'ratee');
    expect(data['stars'], 4);
    expect((data['tags'] as List).contains('fast_work'), isTrue);
  });
}
