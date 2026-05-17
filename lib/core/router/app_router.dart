import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../../features/auth/presentation/intro_screens.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/pin_confirm_screen.dart';
import '../../features/auth/presentation/pin_set_screen.dart';
import '../../features/auth/presentation/profile_setup_screen.dart';
import '../../features/auth/presentation/role_picker_screen.dart';
import '../../features/chat/presentation/chat_detail_screen.dart';
import '../../features/chat/presentation/chat_list_screen.dart';
import '../../features/eco/presentation/leaderboard_screen.dart';
import '../../features/jobs/presentation/job_confirm_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reports/presentation/report_sheets.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/my_jobs_screen.dart';
import '../../features/posts/presentation/feed_screen.dart';
import '../../features/posts/presentation/new_post_flow.dart';
import '../../features/posts/presentation/repair_details_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: AppRoutes.login,
    refreshListenable: GoRouterRefreshStream(ref),
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      if (auth.isLoading) return null;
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
      GoRoute(path: AppRoutes.home, builder: (_, _) => const FeedScreen()),
      GoRoute(path: AppRoutes.postNew, builder: (_, _) => const NewPostFlow()),
      GoRoute(
        path: AppRoutes.postDetail,
        builder: (_, state) =>
            RepairDetailsScreen(postId: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.jobs, builder: (_, _) => const MyJobsScreen()),
      GoRoute(
        path: AppRoutes.jobDetail,
        builder: (_, state) =>
            JobDetailScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.jobConfirm,
        builder: (_, state) =>
            JobConfirmScreen(jobId: state.pathParameters['id']!),
      ),
      GoRoute(path: AppRoutes.chats, builder: (_, _) => const ChatListScreen()),
      GoRoute(
        path: AppRoutes.chat,
        builder: (_, state) =>
            ChatDetailScreen(chatId: state.pathParameters['chatId']!),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (_, _) => const ProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileEdit,
        builder: (_, _) => const EditProfileScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileOther,
        builder: (_, state) =>
            ProfileScreen(uidOverride: state.pathParameters['uid']),
      ),
      GoRoute(
        path: AppRoutes.ecoLeaderboard,
        builder: (_, _) => const LeaderboardScreen(),
      ),
      GoRoute(path: AppRoutes.report, builder: (_, _) => const ReportFlow()),
    ],
  );
});

class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(this._ref) {
    _ref.listen(authStateProvider, (_, _) => notifyListeners());
  }
  final Ref _ref;
}
