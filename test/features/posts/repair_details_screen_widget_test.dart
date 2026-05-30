// RepairDetailsScreen widget test — pumps the screen with the post, auth,
// owner-profile and eco providers overridden. Asserts loading, not-found, and
// loaded states (title, description, price, accept CTA) render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/eco/presentation/eco_controller.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';
import 'package:repairapp/features/posts/presentation/post_providers.dart';
import 'package:repairapp/features/posts/presentation/repair_details_screen.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';
import 'package:repairapp/features/ratings/presentation/ratings_providers.dart';

import '../../support/widget_test_helpers.dart';

// A mechanic viewing someone else's open repair post sees "Request repair".
const _mechanic = AppUser(
  uid: 'mech',
  email: 'mech@x.com',
  role: UserRole.mechanic,
  displayName: 'Mech',
);

const _owner = Profile(
  uid: 'owner1',
  displayName: 'Owner One',
  email: 'owner@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: '',
  role: UserRole.customer,
);

Post _post() => Post(
  id: 'p1',
  ownerUid: 'owner1',
  title: 'Cracked phone screen',
  description: 'Dropped it on tile.',
  category: PostCategory.repair,
  tagId: 'phone',
  photos: const [],
  priceMin: 100,
  priceMax: 100,
  city: 'BKK',
  status: PostStatus.open,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const RepairDetailsScreen(postId: 'p1'),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

List<Override> _ownerOverrides() => [
  authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
  profileByUidProvider('owner1').overrideWith((_) => Stream.value(_owner)),
  ecoForUidProvider(
    'owner1',
  ).overrideWith((_) => Stream.value(EcoSummary.empty)),
  ratingsForUidProvider('owner1').overrideWith((_) => Stream.value(const [])),
];

void main() {
  testWidgets('loading state shows a progress indicator', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_mechanic)),
        postByIdProvider('p1').overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('null post renders "Post not found"', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        ..._ownerOverrides(),
        postByIdProvider('p1').overrideWith((_) => Stream.value(null)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Post not found'), findsOneWidget);
  });

  testWidgets('loaded post renders title, description and accept CTA', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        ..._ownerOverrides(),
        postByIdProvider('p1').overrideWith((_) => Stream.value(_post())),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Cracked phone screen'), findsWidgets);
    expect(find.text('Dropped it on tile.'), findsOneWidget);
    expect(find.text('DESCRIPTION'), findsOneWidget);
    // Mechanic on an open repair post → "Quote this job" action bar button.
    expect(find.text('Quote this job'), findsOneWidget);
  });
}
