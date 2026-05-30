import 'package:hive/hive.dart';

class AppLockService {
  static const String _boxName = 'app_prefs';
  static const String _key = 'last_active_at';
  static const Duration _timeout = Duration(minutes: 5);

  Box get _box => Hive.box(_boxName);

  /// Returns true when the stored timestamp is older than [_timeout].
  /// Returns false when no timestamp exists (first launch / fresh install).
  bool isTimedOut() {
    final lastMs = _box.get(_key) as int?;
    if (lastMs == null) return false;
    return DateTime.now().millisecondsSinceEpoch - lastMs >
        _timeout.inMilliseconds;
  }

  Future<void> markActive() =>
      _box.put(_key, DateTime.now().millisecondsSinceEpoch);
}
