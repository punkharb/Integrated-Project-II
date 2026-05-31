import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/config/feature_flags.dart';
import 'package:repairapp/features/ai_estimator/data/estimator_client.dart';
import 'package:repairapp/features/ai_estimator/presentation/estimate_button.dart';
import 'package:repairapp/features/ai_estimator/presentation/estimator_providers.dart';

import '../../support/widget_test_helpers.dart';

// Avoids FirebaseRemoteConfig in tests — only public member is aiCostEstimatorEnabled.
class _FakeFlags implements FeatureFlags {
  const _FakeFlags({required this.aiCostEstimatorEnabled});
  @override
  final bool aiCostEstimatorEnabled;
}

// Minimal 1×1 transparent PNG — decodes without error in Image.memory.
final _png = Uint8List.fromList(const [
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  0x00,
  0x00,
  0x00,
  0x01,
  0x00,
  0x00,
  0x00,
  0x01,
  0x08,
  0x06,
  0x00,
  0x00,
  0x00,
  0x1F,
  0x15,
  0xC4,
  0x89,
  0x00,
  0x00,
  0x00,
  0x0A,
  0x49,
  0x44,
  0x41,
  0x54,
  0x78,
  0x9C,
  0x63,
  0x00,
  0x01,
  0x00,
  0x00,
  0x05,
  0x00,
  0x01,
  0x0D,
  0x0A,
  0x2D,
  0xB4,
  0x00,
  0x00,
  0x00,
  0x00,
  0x49,
  0x45,
  0x4E,
  0x44,
  0xAE,
  0x42,
  0x60,
  0x82,
]);

Widget _wrap({
  required Widget child,
  bool flagOn = true,
  EstimatorClient? client,
}) => ProviderScope(
  overrides: [
    featureFlagsProvider.overrideWithValue(
      _FakeFlags(aiCostEstimatorEnabled: flagOn),
    ),
    estimatorClientProvider.overrideWithValue(
      client ?? StubEstimatorClient(seed: 42),
    ),
  ],
  child: MaterialApp(home: Scaffold(body: child)),
);

void main() {
  testWidgets('renders nothing when feature flag is off', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap(
        flagOn: false,
        child: EstimateButton(firstPhoto: _png, onEstimate: (_, _) {}),
      ),
    );
    await tester.pump();
    expect(find.text('AI cost estimate'), findsNothing);
    expect(find.text('Get estimate'), findsNothing);
  });

  testWidgets('shows "Add a photo first" hint when firstPhoto is null', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap(child: EstimateButton(firstPhoto: null, onEstimate: (_, _) {})),
    );
    await tester.pump();
    expect(
      find.text('Add a photo first to get a free estimate.'),
      findsOneWidget,
    );
  });

  testWidgets('"Get estimate" button is disabled without a photo', (
    tester,
  ) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(
      _wrap(child: EstimateButton(firstPhoto: null, onEstimate: (_, _) {})),
    );
    await tester.pump();
    final btn = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(btn.onPressed, isNull);
  });

  testWidgets('shows estimate range and fires onEstimate after tapping', (
    tester,
  ) async {
    setPhoneSurface(tester);
    double? capturedMin;
    double? capturedMax;

    await tester.pumpWidget(
      _wrap(
        child: EstimateButton(
          firstPhoto: _png,
          onEstimate: (min, max) {
            capturedMin = min;
            capturedMax = max;
          },
        ),
      ),
    );
    await tester.pump();

    await tester.tap(find.text('Get estimate'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.textContaining('% confidence'), findsOneWidget);
    expect(capturedMin, isNotNull);
    expect(capturedMax, isNotNull);
    expect(capturedMin! <= capturedMax!, isTrue);
  });
}
