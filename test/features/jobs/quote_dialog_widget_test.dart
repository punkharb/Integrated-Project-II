// Widget tests for showQuoteSheet.
// Covers: title + budget hint rendering, validation (empty / zero / negative /
// non-numeric), successful submission returning the quoted price, barrier
// dismissal returning null, and error-clearing on input.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/jobs/presentation/quote_dialog.dart';
import 'package:repairapp/features/posts/domain/post.dart';
import 'package:repairapp/features/posts/domain/post_status.dart';

import '../../support/widget_test_helpers.dart';

Post _post({double priceMin = 100, double priceMax = 200}) => Post(
  id: 'p1',
  ownerUid: 'owner',
  title: 'Phone screen repair',
  description: 'Cracked screen',
  category: PostCategory.repair,
  photos: const [],
  priceMin: priceMin,
  priceMax: priceMax,
  city: 'Bangkok',
  status: PostStatus.open,
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

/// Wraps the app in a page with an "Open" button that triggers showQuoteSheet.
/// The returned price is written to [result].
Widget _wrap(Post post, ValueNotifier<double?> result) => ProviderScope(
  child: MaterialApp(
    home: Builder(
      builder: (ctx) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              result.value = await showQuoteSheet(context: ctx, post: post);
            },
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  ),
);

void main() {
  group('showQuoteSheet', () {
    testWidgets('renders title, budget range hint, field and send button', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.text('Quote this job'), findsOneWidget);
      expect(find.textContaining('\$100'), findsOneWidget);
      expect(find.textContaining('\$200'), findsOneWidget);
      expect(find.text('Send Quote'), findsOneWidget);
    });

    testWidgets('shows single amount when priceMin == priceMax', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(
        _wrap(_post(priceMin: 150, priceMax: 150), ValueNotifier(null)),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.textContaining('\$150'), findsOneWidget);
      expect(find.textContaining('–'), findsNothing);
    });

    testWidgets('empty submission shows validation error', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send Quote'));
      await tester.pump();

      expect(find.text('Enter a valid price greater than 0'), findsOneWidget);
    });

    testWidgets('zero price shows validation error', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '0');
      await tester.tap(find.text('Send Quote'));
      await tester.pump();

      expect(find.text('Enter a valid price greater than 0'), findsOneWidget);
    });

    testWidgets('negative price shows validation error', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '-50');
      await tester.tap(find.text('Send Quote'));
      await tester.pump();

      expect(find.text('Enter a valid price greater than 0'), findsOneWidget);
    });

    testWidgets('non-numeric input shows validation error', (tester) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'abc');
      await tester.tap(find.text('Send Quote'));
      await tester.pump();

      expect(find.text('Enter a valid price greater than 0'), findsOneWidget);
    });

    testWidgets('valid integer price closes sheet and returns the value', (
      tester,
    ) async {
      setPhoneSurface(tester);
      final result = ValueNotifier<double?>(null);
      await tester.pumpWidget(_wrap(_post(), result));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '175');
      await tester.tap(find.text('Send Quote'));
      await tester.pumpAndSettle();

      expect(result.value, 175.0);
      expect(find.text('Quote this job'), findsNothing);
    });

    testWidgets('valid decimal price closes sheet and returns the value', (
      tester,
    ) async {
      setPhoneSurface(tester);
      final result = ValueNotifier<double?>(null);
      await tester.pumpWidget(_wrap(_post(), result));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '99.50');
      await tester.tap(find.text('Send Quote'));
      await tester.pumpAndSettle();

      expect(result.value, 99.5);
      expect(find.text('Quote this job'), findsNothing);
    });

    testWidgets('dismissing sheet via barrier returns null', (tester) async {
      setPhoneSurface(tester);
      final result = ValueNotifier<double?>(null);
      await tester.pumpWidget(_wrap(_post(), result));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Tap in the top-left corner, outside the bottom sheet
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();

      expect(result.value, isNull);
    });

    testWidgets('typing after a validation error clears the error', (
      tester,
    ) async {
      setPhoneSurface(tester);
      await tester.pumpWidget(_wrap(_post(), ValueNotifier(null)));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // Trigger the error
      await tester.tap(find.text('Send Quote'));
      await tester.pump();
      expect(find.text('Enter a valid price greater than 0'), findsOneWidget);

      // Start typing — error should clear immediately
      await tester.enterText(find.byType(TextField), '1');
      await tester.pump();
      expect(find.text('Enter a valid price greater than 0'), findsNothing);
    });
  });
}
