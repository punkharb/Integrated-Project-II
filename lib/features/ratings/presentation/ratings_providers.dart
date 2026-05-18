import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/rating.dart';
import 'rating_dialog.dart' show ratingDatasourceProvider;

final ratingsForUidProvider = StreamProvider.autoDispose
    .family<List<Rating>, String>((ref, uid) {
      final ds = ref.watch(ratingDatasourceProvider);
      return ds.watchForToUid(uid);
    });
