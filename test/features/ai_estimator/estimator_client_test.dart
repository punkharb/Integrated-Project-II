import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/services/supabase_photo_upload.dart';
import 'package:repairapp/features/ai_estimator/data/estimator_client.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase extends Fake implements SupabaseClient {}

class _FakeUploader extends Fake implements SupabasePhotoUpload {}

void main() {
  group('StubEstimatorClient', () {
    test('returns estimate where min <= max', () async {
      final client = StubEstimatorClient(seed: 0);
      final est = await client.estimateFromPhoto(Uint8List(0));
      expect(est.min, lessThanOrEqualTo(est.max));
    });

    test('confidence is within [0.0, 1.0]', () async {
      final client = StubEstimatorClient(seed: 1);
      final est = await client.estimateFromPhoto(Uint8List(0));
      expect(est.confidence, greaterThanOrEqualTo(0.0));
      expect(est.confidence, lessThanOrEqualTo(1.0));
    });

    test('same seed produces the same first estimate', () async {
      final a = await StubEstimatorClient(
        seed: 42,
      ).estimateFromPhoto(Uint8List(0));
      final b = await StubEstimatorClient(
        seed: 42,
      ).estimateFromPhoto(Uint8List(0));
      expect(a.min, b.min);
      expect(a.max, b.max);
      expect(a.confidence, b.confidence);
    });

    test('accepts optional category and title without throwing', () async {
      final client = StubEstimatorClient(seed: 7);
      final est = await client.estimateFromPhoto(
        Uint8List(0),
        category: 'phones',
        title: 'Cracked screen',
      );
      expect(est.min, lessThanOrEqualTo(est.max));
    });
  });

  group('SupabaseEstimatorClient', () {
    test('throws StateError when uid is empty', () async {
      final client = SupabaseEstimatorClient(
        supabase: _FakeSupabase(),
        uploader: _FakeUploader(),
        uidProvider: () => '',
      );
      await expectLater(
        client.estimateFromPhoto(Uint8List(0)),
        throwsA(isA<StateError>()),
      );
    });
  });
}
