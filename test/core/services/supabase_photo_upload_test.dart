// SupabasePhotoUpload unit tests.
//
// Tests the size guard in isolation. Log.warn is fail-safe around Crashlytics
// (see log.dart), so the guard exception reaches the test cleanly without
// requiring Firebase to be initialized.

import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:repairapp/core/services/supabase_photo_upload.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

const _twoMb = 2 * 1024 * 1024;

SupabasePhotoUpload _svc() =>
    SupabasePhotoUpload(client: _MockSupabaseClient());

void main() {
  group('uploadPortfolioPhoto size guard', () {
    test('accepts bytes exactly at the 2 MB limit', () async {
      final svc = _svc();
      final atLimit = Uint8List(_twoMb);
      // Guard passes — client.storage is reached next, which returns null from
      // the mock and throws a TypeError. That proves the guard itself did NOT
      // reject the bytes.
      await expectLater(
        svc.uploadPortfolioPhoto(uid: 'u1', filename: 'x.jpg', bytes: atLimit),
        throwsA(
          isNot(predicate<Object>((e) => e.toString().contains('too large'))),
        ),
      );
    });

    test('rejects bytes one byte over the 2 MB limit', () async {
      final svc = _svc();
      final tooBig = Uint8List(_twoMb + 1);
      await expectLater(
        svc.uploadPortfolioPhoto(uid: 'u1', filename: 'x.jpg', bytes: tooBig),
        throwsA(
          predicate<Exception>((e) => e.toString().contains('too large')),
        ),
      );
    });

    test('error message includes the size in MB', () async {
      final svc = _svc();
      final tooBig = Uint8List(_twoMb + 1);
      await expectLater(
        svc.uploadPortfolioPhoto(uid: 'u1', filename: 'x.jpg', bytes: tooBig),
        throwsA(predicate<Exception>((e) => e.toString().contains('MB'))),
      );
    });
  });
}
