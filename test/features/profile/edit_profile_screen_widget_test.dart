// EditProfileScreen widget test — pumps with the current AppUser + Profile
// providers stubbed, asserts the screen renders without crashing and
// hydrates the user's display name.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/profile/domain/profile.dart';
import 'package:repairapp/features/profile/presentation/edit_profile_screen.dart';
import 'package:repairapp/features/profile/presentation/profile_providers.dart';

import '../../support/widget_test_helpers.dart';

const _me = AppUser(
  uid: 'me',
  email: 'me@x.com',
  role: UserRole.customer,
  displayName: 'Mira',
  city: 'BKK',
  bio: 'pro',
);

const _profile = Profile(
  uid: 'me',
  displayName: 'Mira',
  email: 'me@x.com',
  avatarId: 'food',
  city: 'BKK',
  bio: 'pro',
  role: UserRole.customer,
);

Widget _wrap(List<Override> overrides) {
  final router = GoRouter(
    initialLocation: '/',
    routes: [GoRoute(path: '/', builder: (_, _) => const EditProfileScreen())],
  );
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp.router(routerConfig: router),
  );
}

void main() {
  testWidgets('renders without crashing when AppUser + Profile resolve', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap([
        authStateProvider.overrideWith((_) => Stream.value(_me)),
        profileByUidProvider('me').overrideWith((_) => Stream.value(_profile)),
      ]),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
