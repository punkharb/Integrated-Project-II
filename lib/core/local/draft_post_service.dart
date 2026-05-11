import 'package:hive/hive.dart';

class DraftPostService {
  static const String _boxName = 'app_prefs';
  static const String _key = 'draft_post';

  Box get _box => Hive.box(_boxName);

  Future<void> save(Map<String, dynamic> draft) async {
    await _box.put(_key, draft);
  }

  Map<String, dynamic>? load() {
    final raw = _box.get(_key);
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }

  Future<void> clear() => _box.delete(_key);
}
