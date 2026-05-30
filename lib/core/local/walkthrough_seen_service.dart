import 'package:hive/hive.dart';

class WalkthroughSeenService {
  static const String _boxName = 'app_prefs';
  static const String _key = 'has_seen_walkthrough';

  Box get _box => Hive.box(_boxName);

  bool hasSeen() => _box.get(_key, defaultValue: false) as bool;

  Future<void> markSeen() => _box.put(_key, true);
}
