import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, required this.filled});

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    // Figma spec (35:943): 6 circles, size 16, gap 12 (12px pl on each from
    // 2nd onward), border #9ca3af opacity 0.4 width 1, no fill by default.
    // Filled circles use AppColors.primary for clear progress.
    return Semantics(
      label: 'PIN $filled of $length entered',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(length, (i) {
          final on = i < filled;
          return Padding(
            padding: EdgeInsets.only(left: i == 0 ? 0 : 12),
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: on ? AppColors.primary : Colors.transparent,
                border: Border.all(
                  color: on
                      ? AppColors.primary
                      : const Color(0xFF9CA3AF).withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
