class AppRoutes {
  AppRoutes._();

  static const String login = '/login';
  static const String signup = '/signup';
  static const String home = '/home';
  static const String postNew = '/post/new';
  static const String postDetail = '/post/:id';
  static const String postQuote = '/post/:id/quote';
  static const String jobs = '/jobs';
  static const String jobDetail = '/job/:id';
  static const String jobConfirm = '/job/:id/confirm';
  static const String chats = '/chats';
  static const String chat = '/chat/:chatId';
  static const String profile = '/profile';
  static const String profileOther = '/profile/:uid';
  static const String profileEdit = '/profile/edit';
  static const String eco = '/eco';
  static const String ecoLeaderboard = '/eco/leaderboard';
}
