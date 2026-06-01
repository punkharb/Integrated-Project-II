import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/local/walkthrough_seen_service.dart';
import '../../features/auth/domain/user_role.dart';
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
import '../../features/profile/presentation/badges_screen.dart';
import '../../features/profile/presentation/edit_profile_screen.dart';
import '../../features/profile/presentation/history_screen.dart';
import '../../features/profile/presentation/profile_screen.dart';
import '../../features/reports/presentation/report_sheets.dart';
import '../../features/jobs/presentation/job_detail_screen.dart';
import '../../features/jobs/presentation/my_jobs_screen.dart';
import '../../features/posts/presentation/edit_post_screen.dart';
import '../../features/posts/presentation/feed_screen.dart';
import '../../features/posts/presentation/new_post_flow.dart';
import '../../features/posts/presentation/repair_details_screen.dart';
import 'app_routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final seenWalkthrough = WalkthroughSeenService().hasSeen();
  return GoRouter(
    initialLocation: seenWalkthrough ? AppRoutes.login : AppRoutes.walkthrough,
    refreshListenable: GoRouterRefreshStream(ref),
    redirect: (context, state) {
      final auth = ref.read(authStateProvider);
      if (auth.isLoading) return null;
      // Check FirebaseAuth.currentUser synchronously so:
      //  - a fresh signOut() is honored immediately (currentUser goes null
      //    before the authStateProvider stream re-emits), and
      //  - a fresh signIn() is honored immediately (currentUser is non-null
      //    before the Firestore users-doc snapshot lands in
      //    authStateProvider). The extra `auth.asData?.value != null` clause
      //    was over-cautious and caused the post-login spinner hang.
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final loggedIn = firebaseUser != null;
      final loc = state.matchedLocation;
      final isUnauthRoute =
          loc == AppRoutes.walkthrough ||
          loc == AppRoutes.login ||
          loc == AppRoutes.signup;
      // Onboarding routes are exempt from both auth redirects:
      //  - unauthenticated users start here (pre-account creation)
      //  - authenticated users stay here after createUserWithEmailAndPassword
      //    fires mid-flow (profile Done → role → PIN)
      final isOnboardingRoute = loc.startsWith('/onboarding');
      // Gate: force first-time users through the walkthrough before login/register.
      // hasSeen() is re-read each call so it reflects the state after _goAndMarkSeen().
      if (!loggedIn &&
          !WalkthroughSeenService().hasSeen() &&
          loc != AppRoutes.walkthrough) {
        return AppRoutes.walkthrough;
      }
      if (!isOnboardingRoute) {
        if (!loggedIn && !isUnauthRoute) return AppRoutes.login;
        if (loggedIn && isUnauthRoute) return AppRoutes.home;
      }
      // Role guard (R2 / projectscope § 7): `/post/new` is customer-only.
      // Fail-open if the role isn't resolved yet (null / loading / unknown) —
      // the NewPostFlow screen + Firestore rules still gate the actual write.
      // Carry the denial intent in the destination URL (`?denied=post`) rather
      // than mutating a provider from inside `redirect`: redirect can fire
      // multiple times via refreshListenable, so out-of-band provider state is
      // fragile. FeedScreen reads the query param, shows the SnackBar once, then
      // consumes it by navigating to the bare `/home`.
      if (loc == AppRoutes.postNew) {
        final role = auth.asData?.value?.role;
        if (role == UserRole.mechanic) {
          return '${AppRoutes.home}?denied=post';
        }
      }
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.walkthrough,
        builder: (_, _) => const IntroScreens(),
      ),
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
      GoRoute(path: AppRoutes.home, builder: (_, _) => const FeedScreen()),
      GoRoute(path: AppRoutes.postNew, builder: (_, _) => const NewPostFlow()),
      GoRoute(
        path: AppRoutes.postDetail,
        builder: (_, state) =>
            RepairDetailsScreen(postId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: AppRoutes.postEdit,
        builder: (_, state) =>
            EditPostScreen(postId: state.pathParameters['id']!),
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
        path: AppRoutes.profileHistory,
        builder: (_, _) => const HistoryScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileHistoryOther,
        builder: (_, state) =>
            HistoryScreen(uidOverride: state.pathParameters['uid']),
      ),
      GoRoute(
        path: AppRoutes.profileBadges,
        builder: (_, _) => const BadgesScreen(),
      ),
      GoRoute(
        path: AppRoutes.profileBadgesOther,
        builder: (_, state) =>
            BadgesScreen(uidOverride: state.pathParameters['uid']),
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
    // Also listen directly to FirebaseAuth so the redirect re-runs the moment
    // sign-in / sign-out flips currentUser, without waiting for the Firestore
    // users-doc snapshot the Riverpod stream depends on.
    _sub = FirebaseAuth.instance.authStateChanges().listen(
      (_) => notifyListeners(),
    );
  }
  final Ref _ref;
  StreamSubscription<User?>? _sub;

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
