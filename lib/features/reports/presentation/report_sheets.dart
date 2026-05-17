import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/report_firestore_datasource.dart';
import '../domain/report.dart';

final reportDatasourceProvider = Provider<ReportFirestoreDatasource>(
  (_) => ReportFirestoreDatasource(),
);

class ReportFlow extends ConsumerStatefulWidget {
  const ReportFlow({super.key, this.subjectUid, this.postId});
  final String? subjectUid;
  final String? postId;

  @override
  ConsumerState<ReportFlow> createState() => _ReportFlowState();
}

class _ReportFlowState extends ConsumerState<ReportFlow> {
  int _step = 0;
  ReportReason? _reason;
  final _details = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _busy = true);
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null || _reason == null) return;
    await ref
        .read(reportDatasourceProvider)
        .submit(
          reporterUid: me.uid,
          report: NewReport(
            reason: _reason!,
            details: _details.text,
            subjectUid: widget.subjectUid,
            postId: widget.postId,
          ),
        );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _step = 3;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppTopBar(
        title: 'Report a problem',
        onBack: () {
          if (_step > 0 && _step < 3) {
            setState(() => _step--);
          } else {
            context.pop();
          }
        },
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              ProgressStepper(total: 4, current: _step),
              const SizedBox(height: AppSpacing.xl),
              Expanded(child: _stepBody()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('What happened?', style: AppTypography.headingL),
            const SizedBox(height: AppSpacing.l),
            for (final r in ReportReason.values)
              _ReasonTile(
                reason: r,
                selected: _reason == r,
                onTap: () => setState(() => _reason = r),
              ),
            const Spacer(),
            PrimaryButton(
              label: 'Next',
              onPressed: _reason == null
                  ? null
                  : () => setState(() => _step = 1),
            ),
          ],
        );
      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tell us more', style: AppTypography.headingL),
            const SizedBox(height: AppSpacing.s),
            Text(
              'Help us understand what went wrong. Your report is private.',
              style: AppTypography.bodyM,
            ),
            const SizedBox(height: AppSpacing.l),
            Expanded(
              child: TextField(
                controller: _details,
                onChanged: (_) => setState(() {}),
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                decoration: InputDecoration(
                  hintText: 'Describe what happened…',
                  filled: true,
                  fillColor: AppColors.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.m),
                    borderSide: const BorderSide(color: AppColors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.l),
            PrimaryButton(
              label: 'Review',
              onPressed: _details.text.trim().isEmpty
                  ? null
                  : () => setState(() => _step = 2),
            ),
          ],
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Review', style: AppTypography.headingL),
            const SizedBox(height: AppSpacing.l),
            Text('Reason: ${_reason!.label}', style: AppTypography.bodyL),
            const SizedBox(height: AppSpacing.s),
            Text(_details.text, style: AppTypography.bodyM),
            const Spacer(),
            PrimaryButton(label: 'Submit', loading: _busy, onPressed: _submit),
          ],
        );
      case 3:
      default:
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle, size: 96, color: AppColors.primary),
            const SizedBox(height: AppSpacing.l),
            Text(
              'Thanks for telling us',
              style: AppTypography.headingL,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.m),
            Text(
              'Our team will review and act if needed.',
              style: AppTypography.bodyM,
              textAlign: TextAlign.center,
            ),
            const Spacer(),
            PrimaryButton(label: 'Done', onPressed: () => context.pop()),
          ],
        );
    }
  }
}

class _ReasonTile extends StatelessWidget {
  const _ReasonTile({
    required this.reason,
    required this.selected,
    required this.onTap,
  });
  final ReportReason reason;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: selected ? AppColors.surfaceAlt : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.m),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1,
              ),
              borderRadius: BorderRadius.circular(AppRadius.m),
            ),
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Row(
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: selected ? AppColors.primary : AppColors.textMuted,
                ),
                const SizedBox(width: AppSpacing.m),
                Text(reason.label, style: AppTypography.bodyL),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
