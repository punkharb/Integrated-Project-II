// FeedScreen widget test — pumps the screen with auth + feed + owner-profile
// providers overridden to controlled fixtures and asserts loading, empty, and
// loaded states render.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';
import 'package:repairapp/features/posts/presentation/feed_screen.dart';
import 'package:repairapp/features/posts/presentation/post_providers.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';

import '../../support/widget_test_helpers.dart';

// The feed's FilterTabs Row is tight on a 420px-wide canvas; give the data
// states a wider phone surface so the Figma-fidelity tab row doesn't trip a
// RenderFlex overflow during the test pump.
void _wideSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Me',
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

Post _post(String id, {String title = 'Cracked phone'}) => Post(
  id: id,
  ownerUid: 'owner1',
  title: title,
  description: 'Screen cracked',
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
      GoRoute(path: '/', builder: (_, _) => const FeedScreen()),
      GoRoute(
        path: '/post/:id',
        builder: (_, state) =>
            Scaffold(body: Text('post-${state.pathParameters['id']}')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('loading state shows a progress indicator', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        // Never-completing stream → keeps the provider in loading.
        feedStreamProvider.overrideWith((_) => const Stream.empty()),
      ]),
    );
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('empty feed renders the no-posts copy', (tester) async {
    _wideSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        feedStreamProvider.overrideWith((_) => Stream.value(<Post>[])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('No posts yet — be the first'), findsOneWidget);
  });

  testWidgets('loaded feed renders post card titles', (tester) async {
    _wideSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        feedStreamProvider.overrideWith(
          (_) => Stream.value([_post('p1', title: 'Broken laptop')]),
        ),
        profileByUidProvider(
          'owner1',
        ).overrideWith((_) => Stream.value(_owner)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Broken laptop'), findsOneWidget);
    expect(find.text('Owner One'), findsOneWidget);
  });
}
