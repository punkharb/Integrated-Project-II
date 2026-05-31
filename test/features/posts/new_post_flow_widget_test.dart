// NewPostFlow widget test — pumps the multi-step new-post wizard with the
// new-post controller + auth overridden. Asserts the step-1 chrome renders and
// that the controller's photo-validation drives the Continue button.

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/posts/presentation/new_post_controller.dart';
import 'package:repairapp/features/posts/presentation/new_post_flow.dart';
import 'package:repairapp/shared/widgets/widgets.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Me',
);

// A minimal valid 1x1 transparent PNG so _PhotoSlot's Image.memory decodes
// without throwing "Invalid image data".
final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

/// Seeds [NewPostController] with a starting state so we can exercise the
/// validation gates without an image picker or Supabase. Codegen Notifiers
/// seed via a `build()` override (no constructor ref param).
class _SeededNewPostController extends NewPostController {
  _SeededNewPostController(this._initial);
  final NewPostFormState _initial;
  @override
  NewPostFormState build() => _initial;
}

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (_, _) => const NewPostFlow()),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
    ],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders step-1 chrome (progress header + photos prompt)', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([authStateProvider.overrideWith((_) => Stream.value(_me))]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('STEP 1 OF 4'), findsOneWidget);
    expect(find.text('Photos'), findsOneWidget);
    expect(find.text("Show what you're posting"), findsOneWidget);
  });

  testWidgets('Continue is disabled with no photos', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([authStateProvider.overrideWith((_) => Stream.value(_me))]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final footer = tester.widget<StepFooter>(find.byType(StepFooter));
    expect(footer.onPrimary, isNull);
  });

  testWidgets('Continue is enabled once the controller has >=2 photos', (
    tester,
  ) async {
    setPhoneSurface(tester);
    final twoPhotos = NewPostFormState(photoBytes: [_png, _png]);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        newPostControllerProvider.overrideWith(
          () => _SeededNewPostController(twoPhotos),
        ),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    final footer = tester.widget<StepFooter>(find.byType(StepFooter));
    expect(footer.onPrimary, isNotNull);
  });
}
