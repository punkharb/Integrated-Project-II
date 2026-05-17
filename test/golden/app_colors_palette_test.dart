import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/theme/app_colors.dart';

void main() {
  testWidgets('AppColors palette renders to golden', (tester) async {
    // Golden tests are platform-sensitive (font hinting differs across OS).
    // Generated on Windows; CI runs Linux — gated via `golden` tag.
    const swatches = <(String, Color)>[
      ('primary', AppColors.primary),
      ('accent', AppColors.accent),
      ('surface', AppColors.surface),
      ('surfaceAlt', AppColors.surfaceAlt),
      ('background', AppColors.background),
      ('error', AppColors.error),
      ('primaryOn', AppColors.primaryOn),
      ('textPrimary', AppColors.textPrimary),
      ('textMuted', AppColors.textMuted),
      ('divider', AppColors.divider),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          backgroundColor: Colors.white,
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (name, color) in swatches)
                  Container(
                    height: 32,
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    color: color,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      name,
                      style: TextStyle(
                        color: color.computeLuminance() > 0.5
                            ? Colors.black
                            : Colors.white,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );

    await expectLater(find.byType(Scaffold), matchesGoldenFile('palette.png'));
  }, tags: ['golden']);
}
