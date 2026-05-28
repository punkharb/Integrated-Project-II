// ChatListScreen widget test — pumps with overridden auth + chats providers.
// Asserts header, empty-state copy, and the signed-out fallback.
//
// We intentionally focus on the EMPTY state path. Rendering a chat tile pulls
// in profileByUidProvider + postByIdProvider + unreadCountProvider transitive
// reads which would over-couple this surface to other features.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/chat/domain/chat.dart';
import 'package:repairapp/features/chat/presentation/chat_list_screen.dart';
import 'package:repairapp/features/chat/presentation/chat_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(uid: 'me', email: 'me@x.com', role: UserRole.customer);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const ChatListScreen()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
      GoRoute(
        path: '/jobs',
        builder: (_, _) => const Scaffold(body: Text('jobs')),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, _) => const Scaffold(body: Text('profile')),
      ),
      GoRoute(
        path: '/post/new',
        builder: (_, _) => const Scaffold(body: Text('new-post')),
      ),
      GoRoute(
        path: '/eco/leaderboard',
        builder: (_, _) => const Scaffold(body: Text('lb')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders header + empty state when there are no chats', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        chatsProvider('me').overrideWith((_) => Stream.value(<Chat>[])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Chat'), findsOneWidget);
    expect(find.text('No chats yet'), findsOneWidget);
    expect(
      find.text('Conversations show up here once you match.'),
      findsOneWidget,
    );
  });

  testWidgets('signed-out state renders fallback', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([authStateProvider.overrideWith((_) => Stream.value(null))]),
    );
    await tester.pump();
    expect(find.text('Sign in'), findsOneWidget);
  });
}
