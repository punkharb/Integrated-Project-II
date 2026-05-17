import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../posts/presentation/post_providers.dart';
import 'job_providers.dart';

class JobConfirmScreen extends ConsumerStatefulWidget {
  const JobConfirmScreen({super.key, required this.jobId});
  final String jobId;

  @override
  ConsumerState<JobConfirmScreen> createState() => _JobConfirmScreenState();
}

class _JobConfirmScreenState extends ConsumerState<JobConfirmScreen> {
  bool _busy = false;
  String? _error;

  Future<void> _confirm() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final biometric = ref.read(biometricServiceProvider);
    final available = await biometric.isAvailable();
    if (available) {
      final res = await biometric.confirm(reason: 'Confirm job done');
      if (!res.ok) {
        setState(() {
          _busy = false;
          _error = res.message ?? 'Cancelled';
        });
        return;
      }
    }
    final me = ref.read(authStateProvider).asData?.value;
    final job = ref.read(jobByIdProvider(widget.jobId)).asData?.value;
    if (me == null || job == null) {
      setState(() {
        _busy = false;
        _error = 'Could not load job';
      });
      return;
    }
    final isCustomer = me.uid == job.customerUid;
    final res = await ref
        .read(jobRepositoryProvider)
        .confirmDone(id: job.id, isCustomer: isCustomer);
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => context.pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Confirm'),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              const SizedBox(height: AppSpacing.xxl),
              const Icon(Icons.task_alt, size: 96, color: AppColors.primary),
              const SizedBox(height: AppSpacing.xl),
              Text(
                'Mark this job as done?',
                style: AppTypography.displayL,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.m),
              Text(
                'Both parties must confirm before payment is exchanged in cash.',
                style: AppTypography.bodyM,
                textAlign: TextAlign.center,
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.l),
                Text(
                  _error!,
                  style: AppTypography.bodyM.copyWith(color: AppColors.error),
                ),
              ],
              const Spacer(),
              PrimaryButton(
                label: 'Confirm done',
                loading: _busy,
                onPressed: _confirm,
              ),
              const SizedBox(height: AppSpacing.s),
              SecondaryButton(label: 'Not yet', onPressed: () => context.pop()),
            ],
          ),
        ),
      ),
    );
  }
}
