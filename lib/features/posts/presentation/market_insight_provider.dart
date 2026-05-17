import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class MarketInsight {
  final double min;
  final double max;
  final int sampleCount;
  const MarketInsight({
    required this.min,
    required this.max,
    required this.sampleCount,
  });

  static const empty = MarketInsight(min: 0, max: 0, sampleCount: 0);
}

final marketInsightProvider = FutureProvider.autoDispose
    .family<MarketInsight, String>((ref, tagId) async {
      if (tagId.isEmpty) return MarketInsight.empty;
      final snap = await FirebaseFirestore.instance
          .collection('posts')
          .where('tagId', isEqualTo: tagId)
          .where('status', isEqualTo: 'done')
          .limit(50)
          .get();
      if (snap.docs.isEmpty) return MarketInsight.empty;
      final prices = <double>[];
      for (final d in snap.docs) {
        final mn = (d.data()['priceMin'] as num?)?.toDouble();
        final mx = (d.data()['priceMax'] as num?)?.toDouble();
        if (mn != null) prices.add(mn);
        if (mx != null && mx != mn) prices.add(mx);
      }
      if (prices.isEmpty) return MarketInsight.empty;
      prices.sort();
      final p10 = prices[(prices.length * 0.1).floor()];
      final p90 = prices[((prices.length - 1) * 0.9).floor()];
      return MarketInsight(min: p10, max: p90, sampleCount: snap.docs.length);
    });
