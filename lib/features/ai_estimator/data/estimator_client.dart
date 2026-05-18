import 'dart:math';
import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/services/supabase_photo_upload.dart';
import '../domain/estimate.dart';

abstract class EstimatorClient {
  /// [category] and [title] are optional context that sharpens the Gemini
  /// prompt. Implementations that don't need them (e.g. stub) ignore them.
  Future<Estimate> estimateFromPhoto(
    Uint8List bytes, {
    String? category,
    String? title,
  });
}

class StubEstimatorClient implements EstimatorClient {
  StubEstimatorClient({int? seed}) : _rng = Random(seed);
  final Random _rng;

  @override
  Future<Estimate> estimateFromPhoto(
    Uint8List bytes, {
    String? category,
    String? title,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    final base = 20 + _rng.nextDouble() * 80;
    final spread = 10 + _rng.nextDouble() * 30;
    return Estimate(
      min: base.roundToDouble(),
      max: (base + spread).roundToDouble(),
      confidence: 0.65 + _rng.nextDouble() * 0.3,
    );
  }
}

/// Real estimator — uploads the photo to Supabase Storage (`photo/tmp/{uid}`)
/// and invokes the `estimate-repair-cost` Edge Function, which holds the
/// Gemini key server-side.
class SupabaseEstimatorClient implements EstimatorClient {
  SupabaseEstimatorClient({
    SupabaseClient? supabase,
    SupabasePhotoUpload? uploader,
    required String Function() uidProvider,
  }) : _supabase = supabase ?? Supabase.instance.client,
       _uploader = uploader ?? SupabasePhotoUpload(),
       _uidProvider = uidProvider;

  final SupabaseClient _supabase;
  final SupabasePhotoUpload _uploader;
  final String Function() _uidProvider;

  @override
  Future<Estimate> estimateFromPhoto(
    Uint8List bytes, {
    String? category,
    String? title,
  }) async {
    final uid = _uidProvider();
    if (uid.isEmpty) {
      throw StateError('estimator requires a signed-in user');
    }
    final filename = 'est-${DateTime.now().millisecondsSinceEpoch}.jpg';
    final url = await _uploader.uploadTmp(
      uid: uid,
      filename: filename,
      bytes: bytes,
    );
    final res = await _supabase.functions.invoke(
      'estimate-repair-cost',
      body: <String, dynamic>{
        'imageUrl': url,
        if (category != null && category.isNotEmpty) 'category': category,
        if (title != null && title.isNotEmpty) 'title': title,
      },
    );
    if (res.status >= 400) {
      throw Exception('Estimator failed (${res.status}): ${res.data}');
    }
    final data = res.data;
    if (data is! Map) {
      throw Exception('Estimator returned non-JSON: $data');
    }
    return Estimate(
      min: (data['min'] as num).toDouble(),
      max: (data['max'] as num).toDouble(),
      confidence: (data['confidence'] as num).toDouble(),
    );
  }
}
