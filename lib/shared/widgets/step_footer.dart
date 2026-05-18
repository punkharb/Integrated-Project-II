import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

class StepFooter extends StatelessWidget {
  const StepFooter({
    super.key,
    required this.primaryLabel,
    required this.onPrimary,
    this.onBack,
    this.primaryColor,
    this.busy = false,
  });

  final String primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onBack;
  final Color? primaryColor;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final jakarta = GoogleFonts.plusJakartaSans;
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 40),
      child: Row(
        children: [
          if (onBack != null) ...[
            SizedBox(
              width: 110,
              height: 58,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.background, width: 3),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: onBack,
                child: Text(
                  'Back',
                  style: jakarta(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF424843),
                    letterSpacing: 0.14,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
          ],
          Expanded(
            child: SizedBox(
              height: 58,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor ?? AppColors.primary,
                  foregroundColor: AppColors.primaryOn,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 4,
                ),
                onPressed: busy ? null : onPrimary,
                child: busy
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.primaryOn,
                        ),
                      )
                    : Text(
                        primaryLabel,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          height: 20 / 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.14,
                          color: AppColors.primaryOn,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
