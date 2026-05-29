// ChatDetailScreen widget test — pumps the screen with auth + chat + messages
// providers overridden to controlled fixtures. Asserts the three message-list
// states: loading (spinner), loaded (renders bubble text), and empty.
//
// We deliberately keep `participants` to just the current user and `postId`
// null so the header's profileByUidProvider and the linked-post
// postByIdProvider are never reached — this isolates the surface to the
// messages stream the test actually drives. Image upload / edit flows are out
// of scope here (they require image_picker + Supabase plumbing).

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/chat/domain/chat.dart';
import 'package:repairapp/features/chat/domain/message.dart';
import 'package:repairapp/features/chat/presentation/chat_detail_screen.dart';
import 'package:repairapp/features/chat/presentation/chat_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(uid: 'me', email: 'me@x.com', role: UserRole.customer);

// A chat the current user is the sole listed participant of, with no linked
// post — keeps the header + linked-card transitive providers out of the test.
Chat _chat(String id) => Chat(
  id: id,
  participants: const ['me'],
  lastMessage: 'hi',
  lastMessageAt: DateTime(2026, 1, 1, 9),
  postId: null,
);

Message _msg(String id, String text) => Message(
  id: id,
  senderUid: 'other',
  text: text,
  sentAt: DateTime(2026, 1, 1, 9, 30),
  readBy: const ['other'],
);

Widget _wrap(String chatId, List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => ChatDetailScreen(chatId: chatId),
      ),
      GoRoute(
        path: '/chats',
        builder: (_, _) => const Scaffold(body: Text('chats')),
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
    // A broadcast controller that never emits keeps messagesProvider in the
    // loading state. initState invalidates the provider, so it re-subscribes;
    // broadcast lets that second listen succeed (a single-subscription stream
    // would throw on the re-listen and flip the provider to error → no
    // spinner).
    final pending = StreamController<List<Message>>.broadcast();
    addTearDown(pending.close);

    await tester.pumpWidget(
      _wrap('c1', [
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        chatByIdProvider('c1').overrideWith((_) => Stream.value(_chat('c1'))),
        messagesProvider('c1').overrideWith((_) => pending.stream),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('loaded state renders the message text', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap('c1', [
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        chatByIdProvider('c1').overrideWith((_) => Stream.value(_chat('c1'))),
        messagesProvider(
          'c1',
        ).overrideWith((_) => Stream.value([_msg('m1', 'Hello there friend')])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    expect(find.text('Hello there friend'), findsOneWidget);
    // No loading spinner once data has arrived.
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('empty state renders an empty message list (no bubbles)', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap('c1', [
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        chatByIdProvider('c1').overrideWith((_) => Stream.value(_chat('c1'))),
        messagesProvider('c1').overrideWith((_) => Stream.value(<Message>[])),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // The message ListView builds with zero items: the composer is still
    // present (TextField for "Message…") but no spinner and no bubble text.
    expect(find.byType(ListView), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Composer hint confirms the screen rendered its body, not an error.
    expect(find.byType(TextField), findsOneWidget);
  });
}
