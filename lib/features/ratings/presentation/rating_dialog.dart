import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/rating.dart';
import 'ratings_providers.dart';

const _kTagBg = Color(0xFFF7F4E9);
const _kTagBgSelected = Color(0xFF244535);

/// Returns `true` if the user submitted a rating, `false` if they dismissed
/// the sheet without submitting.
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
  final Set<String> _selectedTags = {};
  bool _busy = false;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final result = await ref
        .read(ratingRepositoryProvider)
        .submit(
          jobId: widget.jobId,
          fromUid: widget.fromUid,
          toUid: widget.toUid,
          stars: _stars,
          comment: _comment.text,
          tags: _selectedTags.toList(growable: false),
        );
    if (!mounted) return;
    result.fold((failure) {
      setState(() => _busy = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure.message)));
    }, (_) => Navigator.of(context).pop(true));
  }

  void _toggleTag(String id) {
    setState(() {
      if (_selectedTags.contains(id)) {
        _selectedTags.remove(id);
      } else {
        _selectedTags.add(id);
      }
    });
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
        const SizedBox(height: AppSpacing.m),
        Text(
          'What stood out? (optional)',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            height: 16 / 12,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.6,
            color: const Color(0xFF424843),
          ),
        ),
        const SizedBox(height: AppSpacing.s),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final t in kRatingTags)
              _TagChip(
                label: t['label']!,
                selected: _selectedTags.contains(t['id']),
                onTap: () => _toggleTag(t['id']!),
              ),
          ],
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

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? _kTagBgSelected : _kTagBg,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF424843),
            ),
          ),
        ),
      ),
    );
  }
}
