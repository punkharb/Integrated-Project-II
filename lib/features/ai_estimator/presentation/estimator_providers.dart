import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../auth/presentation/auth_providers.dart';
import '../data/estimator_client.dart';

part 'estimator_providers.g.dart';

@Riverpod(keepAlive: true)
EstimatorClient estimatorClient(EstimatorClientRef ref) =>
    SupabaseEstimatorClient(
      uidProvider: () =>
          ref.read(authStateProvider).asData?.value?.uid ?? '',
    );
