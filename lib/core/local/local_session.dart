import 'draft_post_service.dart';
import 'feed_cache_service.dart';
import 'recent_chats_service.dart';

/// Clears all account-scoped local caches on sign-out so the next account to
/// use this device never inherits the previous user's data (drafts, recent
/// chats, cached feed). Device-level prefs such as the walkthrough-seen flag
/// and the app-lock timestamp are intentionally left untouched.
class LocalSession {
  LocalSession._();

  static Future<void> clearForSignOut() async {
    await DraftPostService().clear();
    await RecentChatsService().clear();
    await FeedCacheService().clear();
  }
}
