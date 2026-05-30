import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:repairapp/core/local/walkthrough_seen_service.dart';

void main() {
  late Directory dir;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('walkthrough_seen_test_');
    Hive.init(dir.path);
    await Hive.openBox('app_prefs');
  });

  tearDown(() async {
    // Clear the box between tests so each one starts with a blank slate.
    await Hive.box('app_prefs').clear();
  });

  tearDownAll(() async {
    await Hive.close();
    dir.deleteSync(recursive: true);
  });

  group('WalkthroughSeenService', () {
    test('hasSeen() returns false before markSeen() is called', () {
      expect(WalkthroughSeenService().hasSeen(), isFalse);
    });

    test('markSeen() causes hasSeen() to return true', () async {
      await WalkthroughSeenService().markSeen();
      expect(WalkthroughSeenService().hasSeen(), isTrue);
    });

    test(
      'hasSeen() reflects the stored value on a new service instance',
      () async {
        await WalkthroughSeenService().markSeen();
        // Different instance, same underlying Hive box.
        expect(WalkthroughSeenService().hasSeen(), isTrue);
      },
    );
  });
}
