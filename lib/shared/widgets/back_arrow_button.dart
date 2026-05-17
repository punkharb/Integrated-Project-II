import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class BackArrowButton extends StatelessWidget {
  const BackArrowButton({super.key, this.onTap});

  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Go back',
      button: true,
      child: InkWell(
        onTap: onTap ?? () => Navigator.of(context).maybePop(),
        borderRadius: BorderRadius.circular(20),
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Icon(
            Icons.arrow_back,
            size: 24,
            color: AppColors.textPrimary,
            semanticLabel: 'Go back',
          ),
        ),
      ),
    );
  }
}
