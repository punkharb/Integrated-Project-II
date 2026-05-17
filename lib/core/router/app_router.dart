import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/intro_screens.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/pin_confirm_screen.dart';
import '../../features/auth/presentation/pin_set_screen.dart';
import '../../features/auth/presentation/profile_setup_screen.dart';
import '../../features/auth/presentation/role_picker_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      final loggedIn = auth.asData?.value != null;
      final loc = state.matchedLocation;
      final isUnauthRoute =
          loc == AppRoutes.login ||
          loc == AppRoutes.signup ||
          loc.startsWith('/onboarding');
      if (!loggedIn && !isUnauthRoute) return AppRoutes.login;
      if (loggedIn && isUnauthRoute) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.login, builder: (_, _) => const LoginScreen()),
      GoRoute(
        path: AppRoutes.signup,
        redirect: (_, _) => AppRoutes.onboardingProfile,
      ),
      GoRoute(
        path: AppRoutes.onboardingProfile,
        builder: (_, _) => const ProfileSetupScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingRole,
        builder: (_, _) => const RolePickerScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingPinSet,
        builder: (_, _) => const PinSetScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingPinConfirm,
        builder: (_, _) => const PinConfirmScreen(),
      ),
      GoRoute(
        path: AppRoutes.onboardingIntro,
        builder: (_, _) => const IntroScreens(),
      ),
      GoRoute(path: AppRoutes.home, builder: (_, _) => const _HomeStub()),
    ],
  );
});

class _HomeStub extends StatelessWidget {
  const _HomeStub();
  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: Text('Home (Phase 2 next)')));
  }
}
