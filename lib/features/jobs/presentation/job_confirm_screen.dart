import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/auth_repository.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/onboarding_controller.dart';
import '../../chat/data/chat_firestore_datasource.dart';
import '../../chat/domain/chat_repository.dart';
import '../../chat/presentation/chat_providers.dart';
import '../domain/job.dart';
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
    final me = ref.read(authStateProvider).asData?.value;
    final job = ref.read(jobByIdProvider(widget.jobId)).asData?.value;
    if (me == null) {
      setState(() => _error = 'Not signed in');
      return;
    }
    if (job == null) {
      // Build() gates the button on AsyncData; this is a defensive
      // fallback (shouldn't fire in normal flow).
      setState(() => _error = 'Could not load job');
      return;
    }
    if (job.customerUid != me.uid && job.mechanicUid != me.uid) {
      setState(() => _error = 'You are not part of this job');
      return;
    }

    // PIN gate (matches Request Repair flow). On first-ever sensitive
    // action the dialog acts as one-time PIN setup.
    final pinSvc = ref.read(pinServiceProvider);
    final hasPin = await pinSvc.hasPin();
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConfirmPinDialog(create: !hasPin),
    );
    if (ok != true) return;
    if (!mounted) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final isCustomer = me.uid == job.customerUid;
    debugPrint(
      'jc confirmDone start: jobId=${job.id} isCustomer=$isCustomer uid=${me.uid} customer=${job.customerUid} mechanic=${job.mechanicUid}',
    );
    final res = await ref
        .read(jobRepositoryProvider)
        .confirmDone(id: job.id, isCustomer: isCustomer);
    if (!mounted) return;
    final failure = res.fold<String?>((f) => f.message, (_) => null);
    if (failure != null) {
      debugPrint('jc confirmDone FAILED: $failure');
      setState(() {
        _busy = false;
        _error = failure;
      });
      return;
    }
    debugPrint('jc confirmDone OK');

    // Whichever side confirmed last triggers the cascade. Detect from the
    // pre-confirm snapshot.
    final otherBefore = isCustomer
        ? job.mechanicConfirmedDone
        : job.customerConfirmedDone;
    final justFinished = otherBefore;

    // System chat message to other party. Rating happens in chat — the
    // rater role (customer for repair, buyer for sell) sees a banner CTA
    // there and rates whenever convenient, regardless of who confirmed
    // second. Confirm screen stays minimal.
    final chatRepo = ref.read(chatRepositoryProvider);
    unawaited(
      _notifyOtherParty(
        repo: chatRepo,
        job: job,
        me: me,
        isCustomer: isCustomer,
        bothNow: justFinished,
      ),
    );

    context.pop();
  }

  Future<void> _notifyOtherParty({
    required ChatRepository repo,
    required Job job,
    required AppUser me,
    required bool isCustomer,
    required bool bothNow,
  }) async {
    try {
      final chatId = ChatFirestoreDatasource.pairChatId(
        job.customerUid,
        job.mechanicUid,
      );
      final whoLabel = isCustomer ? 'Customer' : 'Mechanic';
      final text = bothNow
          ? '✅ $whoLabel confirmed — job is done! Cash on completion.'
          : '✅ $whoLabel marked the job done. Tap "Confirm done" on your side to finish.';

      // Ensure pair chat doc exists (idempotent). Without this the first
      // confirm-done before any chat write would fail rules.
      await repo.openOrCreate(
        postId: job.postId,
        customerUid: job.customerUid,
        mechanicUid: job.mechanicUid,
      );
      await repo.sendMessage(
        chatId: chatId,
        senderUid: me.uid,
        text: text,
        isSystem: true,
      );
    } catch (e) {
      debugPrint('jc notifyOtherParty swallowed: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobAsync = ref.watch(jobByIdProvider(widget.jobId));
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Confirm'),
      body: SafeArea(
        child: jobAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Text(
                'Failed to load job: $e',
                style: AppTypography.bodyM.copyWith(color: AppColors.error),
                textAlign: TextAlign.center,
              ),
            ),
          ),
          data: (job) {
            if (job == null) {
              return Center(
                child: Text('Job not found', style: AppTypography.bodyM),
              );
            }
            return Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: [
                  const SizedBox(height: AppSpacing.xxl),
                  const Icon(
                    Icons.task_alt,
                    size: 96,
                    color: AppColors.primary,
                  ),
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
                      style: AppTypography.bodyM.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  const Spacer(),
                  PrimaryButton(
                    label: 'Confirm done',
                    loading: _busy,
                    onPressed: _confirm,
                  ),
                  const SizedBox(height: AppSpacing.s),
                  SecondaryButton(
                    label: 'Not yet',
                    onPressed: () => context.pop(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ConfirmPinDialog extends ConsumerStatefulWidget {
  const _ConfirmPinDialog({this.create = false});
  final bool create;

  @override
  ConsumerState<_ConfirmPinDialog> createState() => _ConfirmPinDialogState();
}

class _ConfirmPinDialogState extends ConsumerState<_ConfirmPinDialog> {
  String _entry = '';
  String? _error;

  Future<void> _onDigit(int d) async {
    if (_entry.length >= 6) return;
    setState(() {
      _entry = '$_entry$d';
      _error = null;
    });
    if (_entry.length == 6) {
      final pinSvc = ref.read(pinServiceProvider);
      if (widget.create) {
        await pinSvc.setPin(_entry);
        if (!mounted) return;
        Navigator.of(context).pop(true);
      } else {
        final ok = await pinSvc.verifyPin(_entry);
        if (!mounted) return;
        if (ok) {
          Navigator.of(context).pop(true);
        } else {
          setState(() {
            _entry = '';
            _error = 'Wrong PIN — try again';
          });
        }
      }
    }
  }

  void _onBackspace() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.create ? 'Create your PIN' : 'Enter your PIN';
    final subtitle = widget.create
        ? 'Choose a 6-digit PIN to confirm sensitive actions.'
        : 'Confirm with your 6-digit PIN.';
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: AppTypography.headingM)),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
              ],
            ),
            Text(
              subtitle,
              style: AppTypography.bodyM,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            PinDots(length: 6, filled: _entry.length),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(
                _error!,
                style: AppTypography.bodyM.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: 12),
            NumericKeypad(onDigit: _onDigit, onBackspace: _onBackspace),
          ],
        ),
      ),
    );
  }
}
