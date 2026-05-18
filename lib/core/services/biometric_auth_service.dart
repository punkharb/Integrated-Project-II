import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthService {
  BiometricAuthService({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<BiometricResult> confirm({required String reason}) async {
    if (kIsWeb) {
      return const BiometricResult(
        ok: false,
        webFallback: true,
        message: 'Biometric not available on web. Re-enter your password.',
      );
    }
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );
      return BiometricResult(ok: ok);
    } catch (e) {
      return BiometricResult(ok: false, message: e.toString());
    }
  }
}

class BiometricResult {
  final bool ok;
  final bool webFallback;
  final String? message;
  const BiometricResult({
    required this.ok,
    this.webFallback = false,
    this.message,
  });
}
