import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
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
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFC1C8C2)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D032416),
            offset: Offset(0, 4),
            blurRadius: 20,
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.eco, color: Color(0xFF244535), size: 28),
              const SizedBox(width: 10),
              Text(
                'Eco-Impact',
                style: GoogleFonts.libreCaslonText(
                  fontSize: 22,
                  color: const Color(0xFF032416),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Metric(
                  value: _fmtKg(summary.co2SavedKg),
                  label: 'kg CO₂ saved',
                  accent: true,
                ),
              ),
              Container(width: 1, height: 36, color: AppColors.divider),
              Expanded(
                child: _Metric(
                  value: _fmtKg(summary.itemsWeightKg),
                  label: 'kg of stuff',
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${summary.itemsSavedCount} items kept out of landfill so far.',
            style: AppTypography.bodyS,
          ),
        ],
      ),
    );
  }
}

String _fmtKg(double v) {
  if (v >= 100) return v.toStringAsFixed(0);
  if (v >= 10) return v.toStringAsFixed(1);
  return v.toStringAsFixed(2);
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.value,
    required this.label,
    this.accent = false,
  });
  final String value;
  final String label;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          value,
          style: GoogleFonts.libreCaslonText(
            fontSize: 30,
            height: 36 / 30,
            color: accent ? AppColors.accent : AppColors.primary,
          ),
        ),
        const SizedBox(height: 2),
        Text(label, style: AppTypography.bodyS),
      ],
    );
  }
}
