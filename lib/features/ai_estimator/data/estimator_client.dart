import 'dart:math';
import 'dart:typed_data';

import '../domain/estimate.dart';

abstract class EstimatorClient {
  Future<Estimate> estimateFromPhoto(Uint8List bytes);
}

class StubEstimatorClient implements EstimatorClient {
  StubEstimatorClient({int? seed}) : _rng = Random(seed);
  final Random _rng;

  @override
  Future<Estimate> estimateFromPhoto(Uint8List bytes) async {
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
