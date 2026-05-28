import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/feature_flags.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../data/estimator_client.dart';
import '../domain/estimate.dart';

/// Estimator wiring.
///
/// The real path (SupabaseEstimatorClient -> photo upload -> Edge Function
/// `estimate-repair-cost`) is documented in CLAUDE.md as not yet built —
/// the Edge Function is in the planning section, not deployed. Hitting it
/// produced ClientException: Failed to fetch for users. Until the function
/// is live, the stub returns deterministic mock estimates so the UI stays
/// usable. Swap back to SupabaseEstimatorClient once
/// `supabase functions deploy estimate-repair-cost` ships.
final estimatorClientProvider = Provider<EstimatorClient>((ref) {
  return StubEstimatorClient();
});

class EstimateButton extends ConsumerStatefulWidget {
  const EstimateButton({
    super.key,
    required this.firstPhoto,
    required this.onEstimate,
    this.category,
    this.title,
  });

  final Uint8List? firstPhoto;
  final void Function(double min, double max) onEstimate;
  final String? category;
  final String? title;

  @override
  ConsumerState<EstimateButton> createState() => _EstimateButtonState();
}

class _EstimateButtonState extends ConsumerState<EstimateButton> {
  bool _busy = false;
  Estimate? _result;
  String? _error;

  Future<void> _run() async {
    final bytes = widget.firstPhoto;
    if (bytes == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final est = await ref
          .read(estimatorClientProvider)
          .estimateFromPhoto(
            bytes,
            category: widget.category,
            title: widget.title,
          );
      if (!mounted) return;
      setState(() {
        _result = est;
        _busy = false;
      });
      widget.onEstimate(est.min, est.max);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final flags = ref.watch(featureFlagsProvider);
    if (!flags.aiCostEstimatorEnabled) return const SizedBox.shrink();
    final disabled = widget.firstPhoto == null;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(AppRadius.l),
        border: Border.all(color: AppColors.primary, width: 1),
      ),
      padding: const EdgeInsets.all(AppSpacing.l),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.primary),
              const SizedBox(width: 8),
              Text('AI cost estimate', style: AppTypography.headingM),
            ],
          ),
          const SizedBox(height: AppSpacing.s),
          Text(
            disabled
                ? 'Add a photo first to get a free estimate.'
                : 'Tap to get an instant repair-cost estimate.',
            style: AppTypography.bodyM,
          ),
          if (_result != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              'Range: \$${_result!.min.toStringAsFixed(0)} – '
              '\$${_result!.max.toStringAsFixed(0)} '
              '(${(_result!.confidence * 100).toStringAsFixed(0)}% confidence)',
              style: AppTypography.bodyL.copyWith(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: AppSpacing.s),
            Text(
              _error!,
              style: AppTypography.bodyS.copyWith(color: AppColors.error),
            ),
          ],
          const SizedBox(height: AppSpacing.s),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonal(
              onPressed: (disabled || _busy) ? null : _run,
              child: _busy
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Get estimate'),
            ),
          ),
        ],
      ),
    );
  }
}
