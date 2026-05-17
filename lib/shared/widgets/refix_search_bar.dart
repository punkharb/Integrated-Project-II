import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

class RefixSearchBar extends StatelessWidget {
  const RefixSearchBar({
    super.key,
    required this.placeholder,
    this.controller,
    this.onChanged,
  });

  final String placeholder;
  final TextEditingController? controller;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(9999),
        boxShadow: AppColors.cardShadow,
      ),
      padding: const EdgeInsets.fromLTRB(48, 0, 16, 0),
      height: 48,
      child: Stack(
        children: [
          Positioned(
            left: -32,
            top: 0,
            bottom: 0,
            child: Center(
              child: Icon(Icons.search, size: 20, color: AppColors.textMuted),
            ),
          ),
          Center(
            child: TextField(
              controller: controller,
              onChanged: onChanged,
              style: AppTypography.bodyM.copyWith(color: AppColors.textPrimary),
              decoration: InputDecoration(
                isCollapsed: true,
                hintText: placeholder,
                hintStyle: AppTypography.bodyM.copyWith(
                  color: AppColors.textMuted,
                ),
                border: InputBorder.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
