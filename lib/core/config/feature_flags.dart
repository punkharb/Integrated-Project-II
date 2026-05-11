import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class FeatureFlags {
  FeatureFlags._(this._rc);

  static const Map<String, dynamic> _defaults = {
    'ai_cost_estimator_enabled': true,
  };

  final FirebaseRemoteConfig _rc;

  static Future<FeatureFlags> initialize() async {
    final rc = FirebaseRemoteConfig.instance;
    await rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: const Duration(hours: 1),
      ),
    );
    await rc.setDefaults(_defaults);
    try {
      await rc.fetchAndActivate();
    } catch (_) {
      // Offline / first launch — defaults apply.
    }
    return FeatureFlags._(rc);
  }

  bool get aiCostEstimatorEnabled => _rc.getBool('ai_cost_estimator_enabled');
}

final featureFlagsProvider = Provider<FeatureFlags>((ref) {
  throw UnimplementedError('Override featureFlagsProvider in main.dart');
});
