import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/features/auth/presentation/widgets/pin_scaffold.dart';

import '../../support/widget_test_helpers.dart';

Widget _wrap({required VoidCallback onBack}) => MaterialApp(
  home: PinScaffold(
    title: 'Test title',
    subtitle: 'Test subtitle',
    stepActive: 0,
    stepCount: 2,
    onBack: onBack,
    body: const Text('body-slot'),
    keypad: const Text('keypad-slot'),
  ),
);

void main() {
  testWidgets('renders title, subtitle and body slot', (tester) async {
    setPhoneSurface(tester);
    await tester.pumpWidget(_wrap(onBack: () {}));
    await tester.pump();
    expect(find.text('Test title'), findsOneWidget);
    expect(find.text('Test subtitle'), findsOneWidget);
    expect(find.text('body-slot'), findsOneWidget);
  });

  testWidgets('tapping the back arrow invokes onBack callback', (tester) async {
    setPhoneSurface(tester);
    var called = false;
    await tester.pumpWidget(_wrap(onBack: () => called = true));
    await tester.pump();
    await tester.tap(find.byIcon(Icons.arrow_back));
    expect(called, isTrue);
  });
}
