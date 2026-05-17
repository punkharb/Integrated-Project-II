import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import 'eco_controller.dart';

class EcoSummaryCard extends ConsumerWidget {
  const EcoSummaryCard({super.key, required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eco = ref.watch(ecoForUidProvider(uid));
    final summary = eco.asData?.value ?? EcoSummary.empty;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.l),
        border: Border.all(color: AppColors.primary, width: 1),
      ),
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Row(
        children: [
          const Icon(Icons.eco, size: 36, color: AppColors.primary),
          const SizedBox(width: AppSpacing.l),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Your impact', style: AppTypography.headingM),
                const SizedBox(height: 4),
                Text(
                  '${summary.itemsSavedCount} items saved · '
                  '${summary.co2SavedKg.toStringAsFixed(1)} kg CO₂',
                  style: AppTypography.bodyM.copyWith(color: AppColors.primary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
