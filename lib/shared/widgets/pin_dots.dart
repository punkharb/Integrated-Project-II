import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length, required this.filled});

  final int length;
  final int filled;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'PIN $filled of $length entered',
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(length, (i) {
          final on = i < filled;
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 8),
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on ? AppColors.primary : Colors.transparent,
              border: Border.all(color: AppColors.primary, width: 2),
            ),
          );
        }),
      ),
    );
  }
}
