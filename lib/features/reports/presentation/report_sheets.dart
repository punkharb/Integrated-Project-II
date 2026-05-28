import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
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
      appBar: NewPostAppBar(
        onBack: () {
          if (_step > 0 && _step < 3) {
            setState(() => _step--);
          } else {
            context.pop();
          }
        },
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            StepProgressHeader(step: _step + 1, total: 4, label: _stepLabel()),
            Expanded(child: _stepBody()),
          ],
        ),
      ),
      bottomNavigationBar: _footer(),
    );
  }

  String _stepLabel() => switch (_step) {
    0 => 'Reason',
    1 => 'Details',
    2 => 'Review',
    _ => 'Done',
  };

  Widget _footer() {
    switch (_step) {
      case 0:
        return StepFooter(
          primaryLabel: 'Next',
          onPrimary: _reason == null ? null : () => setState(() => _step = 1),
          onBack: () => context.pop(),
        );
      case 1:
        return StepFooter(
          primaryLabel: 'Review',
          onPrimary: _details.text.trim().isEmpty
              ? null
              : () => setState(() => _step = 2),
          onBack: () => setState(() => _step = 0),
        );
      case 2:
        return StepFooter(
          primaryLabel: 'Submit',
          primaryColor: AppColors.accent,
          busy: _busy,
          onPrimary: _submit,
          onBack: () => setState(() => _step = 1),
        );
      default:
        return StepFooter(primaryLabel: 'Done', onPrimary: () => context.pop());
    }
  }

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'What happened?',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 36,
                  height: 38 / 36,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Pick a reason. You can add details next.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: 24),
              for (final r in ReportReason.values) ...[
                _ReasonTile(
                  reason: r,
                  selected: _reason == r,
                  onTap: () => setState(() => _reason = r),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        );
      case 1:
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Tell us more',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 36,
                  height: 38 / 36,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Help us understand what went wrong. Your report is private.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: 16),
              Expanded(
                child: TextField(
                  controller: _details,
                  onChanged: (_) => setState(() {}),
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  style: AppTypography.bodyL,
                  decoration: InputDecoration(
                    hintText: 'Describe what happened…',
                    hintStyle: AppTypography.bodyM,
                    filled: true,
                    fillColor: AppColors.surface,
                    contentPadding: const EdgeInsets.all(16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      case 2:
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Looks right?',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 36,
                  height: 38 / 36,
                  color: Colors.black,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.border),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REASON',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: const Color(0xFF424843),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_reason!.label, style: AppTypography.bodyL),
                    const SizedBox(height: 16),
                    Text(
                      'DETAILS',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                        color: const Color(0xFF424843),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(_details.text, style: AppTypography.bodyM),
                  ],
                ),
              ),
            ],
          ),
        );
      default:
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.check_circle,
                size: 96,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'Thanks for telling us',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 36,
                  height: 38 / 36,
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Our team will review and act if needed.',
                style: AppTypography.bodyM,
                textAlign: TextAlign.center,
              ),
            ],
          ),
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

  IconData get _icon => switch (reason) {
        ReportReason.scam => Icons.warning_amber_rounded,
        ReportReason.notAsDescribed => Icons.search_off,
        ReportReason.harassment => Icons.shield_outlined,
        ReportReason.unsafe => Icons.local_fire_department_outlined,
        ReportReason.spam => Icons.notifications_off_outlined,
        ReportReason.other => Icons.more_horiz,
      };

  @override
  Widget build(BuildContext context) {
    // Figma 35:2213-2253 — Reasons render as flat white cards with a
    // soft-peach icon container + chevron. Selection highlight is a
    // 2px primary border (Figma uses the selected state for the
    // detail step rather than the picker, but we keep visible
    // selection here so the user can confirm before tapping Next).
    return Material(
      color: const Color(0xFFFFFFFF),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFE5E2D8),
          width: selected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: const Color(0x4DFFDBCF), // rgba(255,219,207,0.3)
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(_icon, size: 20, color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  reason.label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 14,
                    height: 20 / 14,
                    letterSpacing: 0.14,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1C1C15),
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                size: 18,
                color: Color(0xFFC1C8C2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
