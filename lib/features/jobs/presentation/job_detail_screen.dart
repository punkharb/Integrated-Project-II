import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/web_confirm_gate.dart';
import '../../chat/data/chat_firestore_datasource.dart';
import '../../posts/presentation/post_providers.dart';
import '../../ratings/presentation/rating_dialog.dart';
import '../../ratings/presentation/ratings_providers.dart';
import '../domain/job.dart';
import '../domain/job_status.dart';
import 'job_providers.dart';

class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.jobId});
  final String jobId;

  Future<void> _start(BuildContext context, WidgetRef ref, Job j) async {
    // Biometric gate for matched -> in_progress. Mobile uses local_auth; web
    // runs a real WebAuthn ceremony (R1 "Web WebAuthn") with password re-auth
    // as the fallback, both via showWebConfirmGate.
    if (kIsWeb) {
      final email = ref.read(authStateProvider).asData?.value?.email ?? '';
      if (email.isEmpty) return;
      if (!context.mounted) return;
      final ok = await showWebConfirmGate(
        context,
        ref,
        reason: 'Confirm to start work',
      );
      if (!ok) return;
    } else {
      final biometric = ref.read(biometricServiceProvider);
      final available = await biometric.isAvailable();
      if (available) {
        final res = await biometric.confirm(reason: 'Confirm to start work');
        if (!res.ok) return;
      }
    }
    await ref.read(jobRepositoryProvider).startWork(j.id);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stream = ref.watch(jobByIdProvider(jobId));
    final me = ref.watch(authStateProvider).asData?.value;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Job'),
      body: stream.when(
        data: (j) {
          if (j == null) return const Center(child: Text('Not found'));
          final isMechanic = me?.uid == j.mechanicUid;
          final isCustomer = me?.uid == j.customerUid;
          final children = <Widget>[
            Text(j.title, style: AppTypography.displayM),
            const SizedBox(height: 8),
            Text(j.status.label, style: AppTypography.bodyM),
            const SizedBox(height: AppSpacing.l),
            Text(
              '\$${j.agreedPrice.toStringAsFixed(0)}',
              style: AppTypography.headingL.copyWith(color: AppColors.primary),
            ),
            const SizedBox(height: AppSpacing.xxl),
            Row(
              children: [
                Expanded(
                  child: _confirmBadge('Customer', j.customerConfirmedDone),
                ),
                const SizedBox(width: AppSpacing.m),
                Expanded(
                  child: _confirmBadge('Mechanic', j.mechanicConfirmedDone),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xxl),
            if (isMechanic && j.status == JobStatus.matched)
              PrimaryButton(
                label: 'Start work',
                onPressed: () => _start(context, ref, j),
              ),
            if (j.status == JobStatus.inProgress)
              PrimaryButton(
                label: 'Confirm done',
                onPressed:
                    (isCustomer && !j.customerConfirmedDone) ||
                        (isMechanic && !j.mechanicConfirmedDone)
                    ? () => context.push('/job/${j.id}/confirm')
                    : null,
              ),
            if (j.status == JobStatus.done && me != null)
              _RateButton(job: j, myUid: me.uid),
            const SizedBox(height: AppSpacing.l),
            SecondaryButton(
              label: 'Open chat',
              onPressed: () => context.push(
                '/chat/${ChatFirestoreDatasource.pairChatId(j.customerUid, j.mechanicUid)}',
              ),
            ),
          ];
          return ListView.builder(
            key: const PageStorageKey('job_detail_screen'),
            padding: const EdgeInsets.all(AppSpacing.l),
            itemCount: children.length,
            itemBuilder: (_, i) => children[i],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text(friendlyError(e))),
      ),
    );
  }

  static Widget _confirmBadge(String label, bool done) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.m,
        vertical: AppSpacing.s,
      ),
      decoration: BoxDecoration(
        color: done ? AppColors.surfaceAlt : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.m),
        border: Border.all(color: done ? AppColors.primary : AppColors.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            done ? Icons.check_circle : Icons.radio_button_unchecked,
            color: done ? AppColors.primary : AppColors.textMuted,
            size: 18,
          ),
          const SizedBox(width: 6),
          Text(label, style: AppTypography.bodyM),
        ],
      ),
    );
  }
}

class _RateButton extends ConsumerWidget {
  const _RateButton({required this.job, required this.myUid});
  final Job job;
  final String myUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alreadyRated =
        ref
            .watch(hasRatedProvider((jobId: job.id, fromUid: myUid)))
            .valueOrNull ??
        true; // default true so button stays hidden while loading

    if (alreadyRated) return const SizedBox.shrink();

    final toUid = myUid == job.mechanicUid ? job.customerUid : job.mechanicUid;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.l),
        PrimaryButton(
          label: 'Rate this job',
          onPressed: () async {
            final submitted = await showRatingSheet(
              context: context,
              jobId: job.id,
              fromUid: myUid,
              toUid: toUid,
            );
            if (submitted) {
              ref.invalidate(hasRatedProvider((jobId: job.id, fromUid: myUid)));
            }
          },
        ),
      ],
    );
  }
}
