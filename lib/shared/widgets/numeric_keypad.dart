import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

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
      childAspectRatio: 1.6,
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
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Center(
            child: Text(
              label,
              style: AppTypography.headingL.copyWith(fontSize: 28),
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
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Center(
            child: Icon(icon, color: AppColors.textPrimary, size: 28),
          ),
        ),
      ),
    );
  }
}
