import 'package:hive/hive.dart';

class RecentChatsService {
  static const String _boxName = 'app_prefs';
  static const String _key = 'recent_chat_ids';
  static const int _capacity = 20;

  Box get _box => Hive.box(_boxName);

  List<String> read() {
    final raw = _box.get(_key);
    if (raw is! List) return const [];
    return raw.cast<String>();
  }

  Future<void> touch(String chatId) async {
    final current = List<String>.from(read())..remove(chatId);
    current.insert(0, chatId);
    if (current.length > _capacity) {
      current.removeRange(_capacity, current.length);
    }
    await _box.put(_key, current);
  }

  /// Wipes the recent-chats list. Called on sign-out so the next account
  /// doesn't inherit the previous user's recent chats.
  Future<void> clear() => _box.delete(_key);
}
