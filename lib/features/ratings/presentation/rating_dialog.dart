import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../data/rating_firestore_datasource.dart';

final ratingDatasourceProvider = Provider<RatingFirestoreDatasource>(
  (_) => RatingFirestoreDatasource(),
);

/// Returns `true` if the user submitted a rating, `false` if they dismissed
/// the sheet without submitting. Callers (e.g. chat detail) use the bool to
/// decide whether to delete the pair chat.
Future<bool> showRatingSheet({
  required BuildContext context,
  required String jobId,
  required String fromUid,
  required String toUid,
}) async {
  final submitted = await showAppBottomSheet<bool>(
    context: context,
    title: 'How was it?',
    child: _RatingForm(jobId: jobId, fromUid: fromUid, toUid: toUid),
  );
  return submitted == true;
}

class _RatingForm extends ConsumerStatefulWidget {
  const _RatingForm({
    required this.jobId,
    required this.fromUid,
    required this.toUid,
  });
  final String jobId;
  final String fromUid;
  final String toUid;

  @override
  ConsumerState<_RatingForm> createState() => _RatingFormState();
}

class _RatingFormState extends ConsumerState<_RatingForm> {
  int _stars = 5;
  final _comment = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    await ref
        .read(ratingDatasourceProvider)
        .submit(
          jobId: widget.jobId,
          fromUid: widget.fromUid,
          toUid: widget.toUid,
          stars: _stars,
          comment: _comment.text,
        );
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) {
            final filled = i < _stars;
            return IconButton(
              onPressed: () => setState(() => _stars = i + 1),
              icon: Icon(
                filled ? Icons.star : Icons.star_border,
                color: AppColors.accent,
                size: 32,
              ),
            );
          }),
        ),
        const SizedBox(height: AppSpacing.l),
        TextField(
          controller: _comment,
          maxLines: 4,
          minLines: 3,
          decoration: InputDecoration(
            hintText: 'Optional comment',
            hintStyle: AppTypography.bodyL.copyWith(color: AppColors.textMuted),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.m),
              borderSide: const BorderSide(color: AppColors.border),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        PrimaryButton(label: 'Submit', loading: _busy, onPressed: _submit),
      ],
    );
  }
}
