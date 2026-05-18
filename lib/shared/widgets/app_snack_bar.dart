import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

enum AppSnackKind { success, info, error }

/// Branded snackbar — replaces the stock Material look (white card +
/// purple ButtonTheme) with our palette + typography. Pinned to the top
/// of the screen so it doesn't fight the bottom nav.
///
/// Usage:
/// ```dart
/// showAppSnackBar(
///   context,
///   message: 'Marked job done',
///   kind: AppSnackKind.success,
/// );
/// ```
void showAppSnackBar(
  BuildContext context, {
  required String message,
  AppSnackKind kind = AppSnackKind.info,
  Duration duration = const Duration(seconds: 4),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  final (Color bg, Color fg, IconData icon) = switch (kind) {
    AppSnackKind.success => (
      AppColors.primary,
      AppColors.primaryOn,
      Icons.check_circle_rounded,
    ),
    AppSnackKind.error => (AppColors.error, Colors.white, Icons.error_rounded),
    AppSnackKind.info => (
      AppColors.surface,
      AppColors.primary,
      Icons.info_rounded,
    ),
  };

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: EdgeInsets.zero,
        duration: duration,
        content: SafeArea(
          bottom: false,
          minimum: const EdgeInsets.only(top: AppSpacing.s),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: AppSpacing.l),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: kind == AppSnackKind.info
                  ? Border.all(color: AppColors.border)
                  : null,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x1A032416),
                  offset: Offset(0, 6),
                  blurRadius: 18,
                ),
              ],
            ),
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
            child: Row(
              children: [
                Icon(icon, color: fg, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    message,
                    style: AppTypography.bodyM.copyWith(
                      color: fg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
}
