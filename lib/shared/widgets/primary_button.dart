import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final child = Semantics(
      button: true,
      label: label,
      enabled: onPressed != null && !loading,
      child: Container(
        width: expand ? double.infinity : null,
        decoration: BoxDecoration(
          color: onPressed == null
              ? const Color(0xFFC1C8C2)
              : AppColors.accent,
          borderRadius: BorderRadius.circular(AppRadius.l),
          boxShadow: onPressed == null ? null : AppColors.fabShadow,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(AppRadius.l),
            onTap: loading ? null : onPressed,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.accentOn,
                        ),
                      )
                    : Text(
                        label,
                        style: AppTypography.button.copyWith(
                          color: AppColors.accentOn,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
    return child;
  }
}
