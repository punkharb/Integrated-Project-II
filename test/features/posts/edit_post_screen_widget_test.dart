// EditPostScreen widget test — pumps with a controlled postByIdProvider
// override and verifies the form seeds from the post and the title heading
// renders.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';
import 'package:repairapp/features/posts/presentation/edit_post_screen.dart';
import 'package:repairapp/features/posts/presentation/post_providers.dart';

import '../../support/widget_test_helpers.dart';

Post _post() => Post(
  id: 'p1',
  ownerUid: 'me',
  title: 'Cracked phone',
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
      GoRoute(
        path: '/',
        builder: (_, _) => const EditPostScreen(postId: 'p1'),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets(
    'seeds form fields from existing post + shows Edit post heading',
    (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        _wrap([
          postByIdProvider('p1').overrideWith((_) => Stream.value(_post())),
        ]),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Edit post'), findsOneWidget);
      // Seeded title appears in the title field.
      expect(
        find.widgetWithText(TextFormField, 'Cracked phone'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(TextFormField, 'Screen cracked'),
        findsOneWidget,
      );
    },
  );

  testWidgets('null post renders "Post not found"', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([postByIdProvider('p1').overrideWith((_) => Stream.value(null))]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Post not found'), findsOneWidget);
  });
}
