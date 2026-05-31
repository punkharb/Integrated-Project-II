class AppRoutes {
  AppRoutes._();

  static const String walkthrough = '/walkthrough';
  static const String login = '/login';
  static const String signup = '/signup';

  static const String onboardingProfile = '/onboarding/profile';
  static const String onboardingRole = '/onboarding/role';
  static const String onboardingPinSet = '/onboarding/pin-set';
  static const String onboardingPinConfirm = '/onboarding/pin-confirm';

  static const String home = '/home';

  static const String postNew = '/post/new';
  static const String postDetail = '/post/:id';
  static const String postEdit = '/post/:id/edit';
  static const String postQuote = '/post/:id/quote';

  static const String jobs = '/jobs';
  static const String jobDetail = '/job/:id';
  static const String jobConfirm = '/job/:id/confirm';

  static const String chats = '/chats';
  static const String chat = '/chat/:chatId';

  static const String profile = '/profile';
  static const String profileOther = '/profile/:uid';
  static const String profileEdit = '/profile/edit';
  static const String profileHistory = '/profile/history';
  static const String profileHistoryOther = '/profile/:uid/history';
  static const String profileBadges = '/profile/badges';
  static const String profileBadgesOther = '/profile/:uid/badges';

  static const String eco = '/eco';
  static const String ecoLeaderboard = '/eco/leaderboard';

  static const String report = '/report';
}
