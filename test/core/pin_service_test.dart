import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/services/pin_service.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  group('PinService', () {
    test('set then verify succeeds', () async {
      final s = PinService();
      await s.setPin('123456');
      expect(await s.verifyPin('123456'), true);
      expect(await s.hasPin(), true);
    });

    test('wrong PIN fails verify', () async {
      final s = PinService();
      await s.setPin('123456');
      expect(await s.verifyPin('999999'), false);
    });

    test('clear removes pin', () async {
      final s = PinService();
      await s.setPin('123456');
      await s.clear();
      expect(await s.hasPin(), false);
    });
  });
}
