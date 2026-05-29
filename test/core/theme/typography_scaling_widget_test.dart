// Typography scaling test (GAP 6) — verifies AppTypography styles render
// without RenderFlex / text-layout exceptions at elevated text scale factors
// (1.5x and 2.0x), which is the dynamic-type accessibility requirement.
//
// We pump a representative spread of styles inside a scrollable column so
// legitimate *vertical* growth doesn't masquerade as a failure; the thing we
// actually guard against is an unhandled layout exception (overflow, infinite
// constraints, etc.) surfacing via tester.takeException().

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/theme/app_typography.dart';

Widget _styleSpread() {
  final samples = <(String, TextStyle)>[
    ('displayXL', AppTypography.displayXL),
    ('displayL', AppTypography.displayL),
    ('displayM', AppTypography.displayM),
    ('headingL', AppTypography.headingL),
    ('headingM', AppTypography.headingM),
    ('bodyL', AppTypography.bodyL),
    ('bodyM', AppTypography.bodyM),
    ('bodyS', AppTypography.bodyS),
    ('caption', AppTypography.caption),
    ('label', AppTypography.label),
    ('button', AppTypography.button),
    ('tab', AppTypography.tab),
    ('chip', AppTypography.chip),
    ('brand', AppTypography.brand),
  ];

  return Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (name, style) in samples)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: 8,
                  horizontal: 16,
                ),
                child: Text('The quick brown fox — $name', style: style),
              ),
            // A couple of common interactive widgets that embed typography, to
            // catch button/label overflow under scale.
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () {},
                child: const Text('Confirm and continue'),
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: TextField(
                decoration: InputDecoration(labelText: 'Describe the problem'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Widget _scaled(double factor) {
  return MaterialApp(
    home: Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(factor)),
        child: _styleSpread(),
      ),
    ),
  );
}

void main() {
  // Use a generously wide phone surface so horizontal text layout has room;
  // the scrollable column absorbs vertical growth from large scale factors.
  void wide(WidgetTester tester) {
    tester.view.physicalSize = const Size(600, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }

  testWidgets('AppTypography styles render with no exception at 1.5x', (
    tester,
  ) async {
    wide(tester);
    await tester.pumpWidget(_scaled(1.5));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('AppTypography styles render with no exception at 2.0x', (
    tester,
  ) async {
    wide(tester);
    await tester.pumpWidget(_scaled(2.0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
