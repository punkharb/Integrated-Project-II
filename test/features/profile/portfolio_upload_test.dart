// Portfolio upload widget tests.
//
// Pumps EditProfileScreen for a mechanic user and verifies that the
// portfolio section renders correctly: add tile present, photo tiles
// render when items exist, and delete button triggers the repo call.

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/profile/domain/portfolio_item.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/domain/profile_repository.dart';
import 'package:repairapp/features/profile/presentation/edit_profile_screen.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';

import '../../support/widget_test_helpers.dart';

class _MockProfileRepo extends Mock implements ProfileRepository {}

const _mechanic = AppUser(
  uid: 'mech1',
  email: 'mech@x.com',
  role: UserRole.mechanic,
  displayName: 'Bob',
  city: 'BKK',
  bio: '',
);

const _mechanicProfile = Profile(
  uid: 'mech1',
  displayName: 'Bob',
  email: 'mech@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: '',
  role: UserRole.mechanic,
);

final _item1 = PortfolioItem(
  id: 'p1',
  photoUrl: 'https://example.com/photo1.jpg',
  createdAt: DateTime(2025),
);

Widget _wrap({
  required _MockProfileRepo repo,
  List<PortfolioItem> portfolioItems = const [],
}) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (_, _) => const EditProfileScreen())],
  );
  return ProviderScope(
    overrides: [
      authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
      profileByUidProvider(
        'mech1',
      ).overrideWith((_) => Stream.value(_mechanicProfile)),
      profileRepositoryProvider.overrideWithValue(repo),
      portfolioProvider(
        'mech1',
      ).overrideWith((_) => Stream.value(portfolioItems)),
    ],
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  late _MockProfileRepo repo;

  setUp(() {
    repo = _MockProfileRepo();
    when(
      () => repo.watchProfile(any()),
    ).thenAnswer((_) => Stream.value(_mechanicProfile));
    when(() => repo.watchPortfolio(any())).thenAnswer((_) => Stream.value([]));
  });

  testWidgets('portfolio section renders with add tile for mechanic', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap(repo: repo));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Portfolio'), findsOneWidget);
    expect(find.byIcon(Icons.add_photo_alternate_outlined), findsOneWidget);
  });

  testWidgets('photo tiles render when portfolio has items', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap(repo: repo, portfolioItems: [_item1]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byIcon(Icons.close), findsOneWidget);
    expect(find.byIcon(Icons.add_photo_alternate_outlined), findsOneWidget);
  });

  testWidgets('add tile hidden when 5 items exist', (tester) async {
    setPhoneSurface(tester);
    final full = List.generate(
      5,
      (i) => PortfolioItem(
        id: 'p$i',
        photoUrl: 'https://example.com/$i.jpg',
        createdAt: DateTime(2025),
      ),
    );
    await tester.pumpWidget(_wrap(repo: repo, portfolioItems: full));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byIcon(Icons.add_photo_alternate_outlined), findsNothing);
    expect(find.byIcon(Icons.close), findsNWidgets(5));
  });

  testWidgets('tapping delete button calls deletePortfolioItem', (
    tester,
  ) async {
    when(
      () => repo.deletePortfolioItem(uid: 'mech1', itemId: 'p1'),
    ).thenAnswer((_) async => const Right(unit));

    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap(repo: repo, portfolioItems: [_item1]));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    await tester.scrollUntilVisible(
      find.byIcon(Icons.close).first,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();

    await tester.tap(find.byIcon(Icons.close).first);
    await tester.pump();

    verify(
      () => repo.deletePortfolioItem(uid: 'mech1', itemId: 'p1'),
    ).called(1);
  });
}
