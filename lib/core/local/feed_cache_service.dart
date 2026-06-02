import 'package:hive/hive.dart';

class FeedCacheService {
  static const String _boxName = 'app_prefs';
  static const String _keyPrefix = 'feed_v1_';
  static const Duration _ttl = Duration(hours: 1);
  static const int _capacity = 50;

  Box get _box => Hive.box(_boxName);

  String _key(String filterHash) => '$_keyPrefix$filterHash';

  Future<void> write(
    String filterHash,
    List<Map<String, dynamic>> items,
  ) async {
    final capped = items.take(_capacity).toList();
    await _box.put(_key(filterHash), {
      'fetchedAt': DateTime.now().toIso8601String(),
      'items': capped,
    });
  }

  List<Map<String, dynamic>>? read(String filterHash) {
    final raw = _box.get(_key(filterHash));
    if (raw is! Map) return null;
    final fetched = DateTime.tryParse(raw['fetchedAt'] as String? ?? '');
    if (fetched == null || DateTime.now().difference(fetched) > _ttl) {
      return null;
    }
    final items = raw['items'];
    if (items is! List) return null;
    return items.cast<Map<String, dynamic>>();
  }

  /// Removes every cached feed entry (all `feed_v1_*` keys). Called on
  /// sign-out so a new account starts with a clean feed.
  Future<void> clear() async {
    final stale = _box.keys
        .where((k) => k is String && k.startsWith(_keyPrefix))
        .toList();
    await _box.deleteAll(stale);
  }
}
