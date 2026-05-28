import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

/// Numeric keypad — Figma 35:957.
///
/// Cells: white bg, radius 12, h 64 / w 106, drop-shadow
/// 0px 1px 1px rgba(0,0,0,0.05), label Inter Medium 24/32 black.
/// Layout: 3 cols x 4 rows. Row 4 is [biometric|0|backspace] — biometric
/// is hidden when [onBiometric] is null, leaving the leftmost cell blank
/// to match Figma's "Button - Spacer for alignment".
class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.onDigit,
    required this.onBackspace,
    this.onBiometric,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback? onBiometric;

  @override
  Widget build(BuildContext context) {
    final cells = <Widget>[
      for (var i = 1; i <= 9; i++) _Key(label: '$i', onTap: () => onDigit(i)),
      _IconKey(
        icon: onBiometric == null ? null : Icons.fingerprint,
        semantic: 'Biometric',
        onTap: onBiometric,
      ),
      _Key(label: '0', onTap: () => onDigit(0)),
      _IconKey(
        icon: Icons.backspace_outlined,
        semantic: 'Delete',
        onTap: onBackspace,
      ),
    ];

    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 3,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 106 / 64,
      children: cells,
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000), // rgba(0,0,0,0.05)
              offset: Offset(0, 1),
              blurRadius: 1,
            ),
          ],
        ),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 24,
                  height: 32 / 24,
                  fontWeight: FontWeight.w500,
                  color: Colors.black,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _IconKey extends StatelessWidget {
  const _IconKey({
    required this.icon,
    required this.semantic,
    required this.onTap,
  });

  final IconData? icon;
  final String semantic;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    if (icon == null) return const SizedBox.shrink();
    return Semantics(
      button: true,
      label: semantic,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Center(
            child: Opacity(
              opacity: 0.8,
              child: Icon(
                icon,
                color: AppColors.textPrimary,
                size: 24,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
