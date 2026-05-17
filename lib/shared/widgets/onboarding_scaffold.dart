import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'back_arrow_button.dart';

class OnboardingScaffold extends StatelessWidget {
  const OnboardingScaffold({
    super.key,
    required this.title,
    required this.subtitle,
    required this.child,
    this.onBack,
    this.showBack = true,
    this.bottom,
  });

  final String title;
  final String subtitle;
  final Widget child;
  final VoidCallback? onBack;
  final bool showBack;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              if (showBack) BackArrowButton(onTap: onBack),
              const SizedBox(height: 24),
              Text(
                title,
                style: GoogleFonts.instrumentSerif(
                  fontSize: 40,
                  height: 44 / 40,
                  letterSpacing: -0.9,
                  color: Colors.black,
                ),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  subtitle,
                  style: AppTypography.bodyM.copyWith(height: 22 / 14),
                ),
              ],
              const SizedBox(height: 24),
              Expanded(child: SingleChildScrollView(child: child)),
              if (bottom != null) ...[bottom!, const SizedBox(height: 24)],
            ],
          ),
        ),
      ),
    );
  }
}
