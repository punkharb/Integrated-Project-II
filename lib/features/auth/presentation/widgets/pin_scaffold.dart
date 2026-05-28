import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';

/// Shared layout for "Set PIN" and "Confirm PIN" screens — matches Figma
/// 35:927 / 35:2 exactly. Beige bg, back button, instrument-serif heading
/// + body subtitle, 2-segment step indicator, body slot (PIN dots + counter
/// or error), keypad at the bottom.
class PinScaffold extends StatelessWidget {
  const PinScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.stepActive,
    required this.stepCount,
    required this.body,
    required this.keypad,
  });

  final String title;
  final String subtitle;
  final int stepActive; // 0-based
  final int stepCount;
  final Widget body;
  final Widget keypad;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header - back button
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 8),
              child: GestureDetector(
                onTap: () => Navigator.maybeOf(context)?.maybePop(),
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(
                    Icons.arrow_back,
                    size: 24,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
            // Main content
            Padding(
              padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.instrumentSerif(
                      fontSize: 40,
                      height: 45 / 40,
                      letterSpacing: -0.72,
                      color: Colors.black,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 14.815),
                  Opacity(
                    opacity: 0.8,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 280),
                      child: Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          height: 20.63 / 16,
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _StepProgress(active: stepActive, count: stepCount),
                  const SizedBox(height: 48),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    child: Center(child: body),
                  ),
                ],
              ),
            ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 40),
              child: keypad,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepProgress extends StatelessWidget {
  const _StepProgress({required this.active, required this.count});
  final int active;
  final int count;

  @override
  Widget build(BuildContext context) {
    // Figma 35:939: active pill 32x4 black, inactive 16x4 #d1d5db opacity 0.5,
    // 6px gap between.
    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Container(
            width: i == active ? 32 : 16,
            height: 4,
            decoration: BoxDecoration(
              color: i == active
                  ? Colors.black
                  : const Color(0xFFD1D5DB).withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(9999),
            ),
          ),
        ],
      ],
    );
  }
}
