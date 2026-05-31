import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../../shared/widgets/app_snack_bar.dart';
import '../../../shared/widgets/avatar_icon_picker.dart';
import '../../../shared/widgets/numeric_keypad.dart';
import '../../../shared/widgets/photo_viewer.dart';
import '../../../shared/widgets/pin_dots.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/onboarding_controller.dart';
import '../../jobs/domain/job.dart';
import '../../jobs/presentation/job_providers.dart';
import '../../posts/domain/post_status.dart';
import '../../posts/presentation/post_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../ratings/presentation/rating_dialog.dart';
import '../domain/message.dart';
import 'chat_providers.dart';

class ChatDetailScreen extends ConsumerStatefulWidget {
  const ChatDetailScreen({super.key, required this.chatId});
  final String chatId;

  @override
  ConsumerState<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends ConsumerState<ChatDetailScreen> {
  final _input = TextEditingController();
  final _search = TextEditingController();
  final _scroll = ScrollController();
  bool _uploading = false;
  XFile? _pendingImage;
  Uint8List? _pendingImageBytes;
  bool _searchOpen = false;

  /// True once we've seen a non-null Chat for this id. Prevents the
  /// "chat deleted → bounce" guard from firing on the brief window between
  /// the screen mounting and Firestore's first snapshot landing (or when
  /// the doc was just written by openOrCreate and the listener hasn't
  /// caught up yet). Without this flag, navigating straight from accept →
  /// chat detail can land you back on the chat list.
  bool _everSawChat = false;

  /// Message currently being replied to (null = no reply banner shown).
  Message? _replyingTo;

  /// Message currently being edited (null = composer is in send mode).
  Message? _editing;

  /// Snapshot of message ids we've already issued a markRead for in this
  /// session — avoids spamming Firestore on every snapshot rebuild.
  final Set<String> _markedRead = <String>{};

  @override
  void initState() {
    super.initState();
    // Force a fresh subscription to the messages stream on every mount.
    // Without this, autoDispose.family can replay a stale cached error/empty
    // state from a previous mount where the chat doc didn't exist yet —
    // the first system message (e.g. job-accepted bubble) never appears
    // until the user navigates away and back.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.invalidate(messagesProvider(widget.chatId));
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _isBlocked(String? otherUid) {
    if (otherUid == null) return false;
    return ref.read(blockedUsersProvider).contains(otherUid);
  }

  void _openImageViewer(String url) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => PhotoViewer(photos: [url]),
      ),
    );
  }

  void _openSearch() {
    setState(() => _searchOpen = true);
  }

  void _closeSearch() {
    setState(() => _searchOpen = false);
    _search.clear();
    ref.read(chatSearchQueryProvider(widget.chatId).notifier).state = '';
  }

  void _onBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.chats);
    }
  }

  Future<void> _openRatingSheet({
    required String jobId,
    required String fromUid,
    required String toUid,
  }) async {
    final submitted = await showRatingSheet(
      context: context,
      jobId: jobId,
      fromUid: fromUid,
      toUid: toUid,
    );
    if (!mounted || !submitted) return;
    // Rating saved → close out the pair chat so the next match between
    // these two starts fresh. openOrCreate is deterministic on the pair
    // id, so a future job recreates the same doc with empty history.
    try {
      await ref.read(chatRepositoryProvider).deleteChat(widget.chatId);
    } catch (e) {
      debugPrint('chat deleteChat swallowed: $e');
    }
  }

  /// Append the current uid to readBy on every visible message that isn't
  /// already read by me and isn't mine. Idempotent + cached per-session.
  void _maybeMarkRead(List<Message> items, String myUid) {
    final unread = <String>[];
    for (final m in items) {
      if (m.senderUid == myUid) continue;
      if (m.readBy.contains(myUid)) continue;
      if (_markedRead.contains(m.id)) continue;
      unread.add(m.id);
    }
    if (unread.isEmpty) return;
    _markedRead.addAll(unread);
    // Fire-and-forget — surfacing a snackbar on every snapshot rebuild
    // would be noisy. Wrap in unawaited+catch so a Firestore rule rejection
    // doesn't bubble up as an unhandled future / JS interop type error.
    () async {
      try {
        await ref
            .read(chatRepositoryProvider)
            .markMessagesRead(
              chatId: widget.chatId,
              uid: myUid,
              messageIds: unread,
            );
      } catch (e) {
        debugPrint('markMessagesRead swallowed: $e');
      }
    }();
  }

  Future<void> _send() async {
    final text = _input.text.trim();
    final pendingImage = _pendingImage;
    final pendingBytes = _pendingImageBytes;
    if (text.isEmpty && pendingImage == null) return;
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) return;

    // Edit branch: write the edit and clear the banner.
    // (_pendingImage is always null here — attach button is disabled in edit mode.)
    final editing = _editing;
    if (editing != null) {
      if (text.isEmpty) return;
      _input.clear();
      setState(() => _editing = null);
      final res = await ref
          .read(chatRepositoryProvider)
          .editMessage(
            chatId: widget.chatId,
            messageId: editing.id,
            newText: text,
          );
      res.fold((failure) {
        if (!mounted) return;
        showAppSnackBar(
          context,
          message: 'Edit failed: ${failure.message}',
          kind: AppSnackKind.error,
        );
      }, (_) {});
      return;
    }

    // Send branch (with optional reply and/or pending image).
    final reply = _replyingTo;
    _input.clear();
    setState(() {
      _replyingTo = null;
      _pendingImage = null;
      _pendingImageBytes = null;
    });

    if (pendingBytes != null) {
      // Upload the staged image then send with optional caption text.
      setState(() => _uploading = true);
      try {
        final uploader = ref.read(supabasePhotoUploadProvider);
        final url = await uploader.uploadChatImage(
          chatId: widget.chatId,
          uid: me.uid,
          bytes: pendingBytes,
        );
        final res = await ref
            .read(chatRepositoryProvider)
            .sendMessage(
              chatId: widget.chatId,
              senderUid: me.uid,
              text: text,
              imageUrl: url,
              replyToMessageId: reply?.id,
              replyToPreview: reply == null ? null : _previewOf(reply),
            );
        res.fold((failure) {
          if (!mounted) return;
          showAppSnackBar(
            context,
            message: 'Send failed: ${failure.message}',
            kind: AppSnackKind.error,
          );
        }, (_) {});
      } catch (e) {
        if (!mounted) return;
        showAppSnackBar(
          context,
          message: friendlyError(e),
          kind: AppSnackKind.error,
        );
      } finally {
        if (mounted) setState(() => _uploading = false);
      }
      return;
    }

    // Text-only send.
    await ref
        .read(chatRepositoryProvider)
        .sendMessage(
          chatId: widget.chatId,
          senderUid: me.uid,
          text: text,
          replyToMessageId: reply?.id,
          replyToPreview: reply == null ? null : _previewOf(reply),
        );
  }

  String _previewOf(Message m) {
    if (m.imageUrl != null && m.text.isEmpty) return '[Photo]';
    final t = m.text;
    return t.length > 80 ? '${t.substring(0, 80)}…' : t;
  }

  void _clearPendingImage() => setState(() {
    _pendingImage = null;
    _pendingImageBytes = null;
  });

  Future<void> _attachImage() async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file == null) return;
    if (!mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pendingImage = file;
      _pendingImageBytes = bytes;
    });
  }

  String? _otherUidOf(List<String> participants, String myUid) {
    for (final p in participants) {
      if (p != myUid) return p;
    }
    return null;
  }

  Future<void> _showOverflow(String? otherUid) async {
    final muted = ref.read(mutedChatsProvider).contains(widget.chatId);
    final blocked = otherUid != null
        ? ref.read(blockedUsersProvider).contains(otherUid)
        : false;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.search),
              title: const Text('Search messages'),
              onTap: () => Navigator.pop(sheetCtx, 'search'),
            ),
            ListTile(
              leading: Icon(
                muted
                    ? Icons.notifications_active_outlined
                    : Icons.notifications_off_outlined,
              ),
              title: Text(muted ? 'Unmute' : 'Mute'),
              onTap: () => Navigator.pop(sheetCtx, 'mute'),
            ),
            if (otherUid != null)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('View profile'),
                onTap: () => Navigator.pop(sheetCtx, 'profile'),
              ),
            if (otherUid != null)
              ListTile(
                leading: const Icon(Icons.task_alt, color: AppColors.primary),
                title: Text(
                  'Finish job',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () => Navigator.pop(sheetCtx, 'finish_job'),
              ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: const Text('Report user'),
              onTap: () => Navigator.pop(sheetCtx, 'report'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: AppColors.error),
              title: Text(
                'Clear chat',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  color: AppColors.error,
                  fontWeight: FontWeight.w500,
                ),
              ),
              onTap: () => Navigator.pop(sheetCtx, 'clear'),
            ),
            if (otherUid != null)
              ListTile(
                leading: const Icon(Icons.block, color: AppColors.error),
                title: Text(
                  blocked ? 'Unblock user' : 'Block user',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: AppColors.error,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                onTap: () => Navigator.pop(sheetCtx, 'block'),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'search':
        _openSearch();
      case 'mute':
        final set = {...ref.read(mutedChatsProvider)};
        if (muted) {
          set.remove(widget.chatId);
        } else {
          set.add(widget.chatId);
        }
        ref.read(mutedChatsProvider.notifier).state = set;
        showAppSnackBar(
          context,
          message: muted ? 'Chat unmuted' : 'Chat muted',
          kind: AppSnackKind.info,
        );
      case 'profile':
        if (otherUid != null) context.push('/profile/$otherUid');
      case 'finish_job':
        if (otherUid != null) await _finishJob(otherUid);
      case 'report':
        context.push(AppRoutes.report);
      case 'clear':
        await _confirmClearChat();
      case 'block':
        if (otherUid != null) await _confirmToggleBlock(otherUid, blocked);
    }
  }

  /// Tap "Mark done" → confirm dialog → PIN gate → flip THIS side's
  /// `confirmedDone` flag on EVERY active job between the pair. No
  /// picker. The other party still needs to confirm on their side; the
  /// post.status cascade fires only when both sides have flipped.
  Future<void> _finishJob(String otherUid) async {
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) return;
    final res = await ref
        .read(jobRepositoryProvider)
        .activeJobsBetween(me.uid, otherUid);
    if (!mounted) return;

    final failure = res.fold<String?>((f) => f.message, (_) => null);
    if (failure != null) {
      showAppSnackBar(
        context,
        message: 'Could not load jobs: $failure',
        kind: AppSnackKind.error,
      );
      return;
    }
    final jobs = res.getOrElse(() => const <Job>[]);
    if (jobs.isEmpty) {
      showAppSnackBar(
        context,
        message: 'No active jobs to finish.',
        kind: AppSnackKind.info,
      );
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(
          jobs.length == 1
              ? 'Mark this job as done?'
              : 'Mark all ${jobs.length} jobs as done?',
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Both parties must confirm before payment is exchanged in cash.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: 12),
              ...jobs.map(
                (j) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.task_alt,
                        size: 16,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          j.title,
                          style: AppTypography.bodyM,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted || ok != true) return;

    // PIN gate (one prompt for all jobs).
    final pinSvc = ref.read(pinServiceProvider);
    final hasPin = await pinSvc.hasPin();
    if (!mounted) return;
    final pinOk = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FinishJobPinDialog(create: !hasPin),
    );
    if (pinOk != true || !mounted) return;

    final repo = ref.read(jobRepositoryProvider);
    final errors = <String>[];
    var fullyDoneCount = 0;
    for (final j in jobs) {
      final amCustomer = j.customerUid == me.uid;
      // If the OTHER party already confirmed before this call, the cascade
      // inside confirmDone will flip job + post to `done`. Count those.
      final otherAlready = amCustomer
          ? j.mechanicConfirmedDone
          : j.customerConfirmedDone;
      final r = await repo.confirmDone(id: j.id, isCustomer: amCustomer);
      r.fold((f) => errors.add('${j.title}: ${f.message}'), (_) {
        if (otherAlready) fullyDoneCount++;
      });
    }
    if (!mounted) return;

    if (errors.isNotEmpty) {
      showAppSnackBar(
        context,
        message: 'Some jobs failed:\n${errors.join('\n')}',
        kind: AppSnackKind.error,
      );
      return;
    }

    if (fullyDoneCount == jobs.length) {
      // Every job we just confirmed had the other side already done — the
      // cascade flipped them to `done`. Keep the chat alive so the rater
      // can submit a review: the existing _RatingBanner appears once the
      // post.status snapshot updates. Chat deletion happens inside
      // _openRatingSheet after the rating is submitted.
      showAppSnackBar(
        context,
        message: jobs.length == 1
            ? 'Job done — leave a rating below.'
            : 'All ${jobs.length} jobs done — leave a rating below.',
        kind: AppSnackKind.success,
      );
      return;
    }

    showAppSnackBar(
      context,
      message: jobs.length == 1
          ? 'Confirmed on your side. Waiting for the other party.'
          : 'Confirmed ${jobs.length} jobs on your side. Waiting for the other party.',
      kind: AppSnackKind.success,
    );
  }

  Future<void> _confirmClearChat() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Clear chat?'),
        content: const Text(
          'All messages in this chat will be permanently deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ref
        .read(chatRepositoryProvider)
        .clearMessages(widget.chatId);
    if (!mounted) return;
    res.fold(
      (failure) => showAppSnackBar(
        context,
        message: 'Failed to clear: ${failure.message}',
        kind: AppSnackKind.error,
      ),
      (_) => showAppSnackBar(
        context,
        message: 'Chat cleared',
        kind: AppSnackKind.success,
      ),
    );
  }

  Future<void> _confirmToggleBlock(
    String otherUid,
    bool currentlyBlocked,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text(currentlyBlocked ? 'Unblock user?' : 'Block user?'),
        content: Text(
          currentlyBlocked
              ? 'You will be able to send messages to this user again.'
              : 'You will not be able to send messages to this user until you unblock them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(currentlyBlocked ? 'Unblock' : 'Block'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final set = {...ref.read(blockedUsersProvider)};
    if (currentlyBlocked) {
      set.remove(otherUid);
    } else {
      set.add(otherUid);
    }
    ref.read(blockedUsersProvider.notifier).state = set;
    showAppSnackBar(
      context,
      message: currentlyBlocked ? 'User unblocked' : 'User blocked',
      kind: AppSnackKind.info,
    );
  }

  Future<void> _showMessageActions(Message msg, String myUid) async {
    final mine = msg.senderUid == myUid;
    final deleted = msg.deleted;
    final canEdit = mine && !deleted && msg.imageUrl == null;
    final canDelete = mine && !deleted;
    final canReply = !deleted;

    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(
                Icons.reply,
                color: canReply ? null : AppColors.textMuted,
              ),
              title: Text(
                'Reply',
                style: TextStyle(color: canReply ? null : AppColors.textMuted),
              ),
              enabled: canReply,
              onTap: canReply ? () => Navigator.pop(sheetCtx, 'reply') : null,
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              // Copy is allowed even on deleted tombstones — graceful no-op
              // (text == ''). Keeps the sheet from looking entirely greyed.
              onTap: () => Navigator.pop(sheetCtx, 'copy'),
            ),
            if (mine) ...[
              ListTile(
                leading: Icon(
                  Icons.edit_outlined,
                  color: canEdit ? null : AppColors.textMuted,
                ),
                title: Text(
                  'Edit',
                  style: TextStyle(color: canEdit ? null : AppColors.textMuted),
                ),
                enabled: canEdit,
                onTap: canEdit ? () => Navigator.pop(sheetCtx, 'edit') : null,
              ),
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: canDelete ? AppColors.error : AppColors.textMuted,
                ),
                title: Text(
                  'Delete',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    color: canDelete ? AppColors.error : AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                enabled: canDelete,
                onTap: canDelete
                    ? () => Navigator.pop(sheetCtx, 'delete')
                    : null,
              ),
            ],
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    switch (choice) {
      case 'reply':
        setState(() {
          _replyingTo = msg;
          _editing = null;
        });
      case 'copy':
        await Clipboard.setData(ClipboardData(text: msg.text));
        if (!mounted) return;
        showAppSnackBar(context, message: 'Copied');
      case 'edit':
        setState(() {
          _editing = msg;
          _replyingTo = null;
          _input.text = msg.text;
          _input.selection = TextSelection.fromPosition(
            TextPosition(offset: _input.text.length),
          );
        });
      case 'delete':
        await _confirmDeleteMessage(msg);
    }
  }

  Future<void> _showSystemMessageActions(Message msg) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy'),
              onTap: () => Navigator.pop(sheetCtx, 'copy'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || choice == null) return;
    if (choice == 'copy') {
      await Clipboard.setData(ClipboardData(text: msg.text));
      if (!mounted) return;
      showAppSnackBar(context, message: 'Copied');
    }
  }

  Future<void> _confirmDeleteMessage(Message msg) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Delete message?'),
        content: const Text(
          'This message will be replaced with a "Message deleted" placeholder for everyone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await ref
        .read(chatRepositoryProvider)
        .deleteMessage(chatId: widget.chatId, messageId: msg.id);
    if (!mounted) return;
    res.fold(
      (failure) => showAppSnackBar(
        context,
        message: 'Delete failed: ${failure.message}',
        kind: AppSnackKind.error,
      ),
      (_) {},
    );
  }

  List<Message> _applySearch(List<Message> items, String query) {
    if (query.isEmpty) return items;
    final q = query.toLowerCase();
    return items
        .where((m) => !m.deleted && m.text.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authStateProvider).asData?.value;
    final messages = ref.watch(messagesProvider(widget.chatId));
    final chatAsync = ref.watch(chatByIdProvider(widget.chatId));
    final chat = chatAsync.asData?.value;
    final otherUid = chat != null && me != null
        ? _otherUidOf(chat.participants, me.uid)
        : null;
    final searchQuery = ref.watch(chatSearchQueryProvider(widget.chatId));
    final blocked = _isBlocked(otherUid);

    // Mark unread messages read on every snapshot. Cheap — `_markedRead`
    // tracks ids already submitted so we never re-fire for the same id.
    final dataItems = messages.asData?.value;
    if (dataItems != null && me != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _maybeMarkRead(dataItems, me.uid);
      });
    }

    // Chat doc got deleted (typical cause: other party finished a job and
    // submitted a rating, which clears the pair chat). Bounce back to the
    // chat list — but only if we previously saw the chat exist. A first-
    // frame null happens when navigating in right after openOrCreate; the
    // snapshot listener may take a tick to emit, and we don't want that
    // transient null to kick the user out of the screen they just arrived
    // on.
    if (chat != null) {
      _everSawChat = true;
    }
    if (_everSawChat && chatAsync.hasValue && chatAsync.value == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (context.canPop()) {
          context.pop();
        } else {
          context.go(AppRoutes.chats);
        }
      });
    }

    // Compute "this user should rate now" from the underlying post.
    // - repair post → rater = post.ownerUid (the customer)
    // - sell post   → rater = post.matchedMechanicUid (the buyer)
    // Banner only renders when post.status == done AND me == rater.
    final postAsync = chat?.postId != null
        ? ref.watch(postByIdProvider(chat!.postId!))
        : null;
    final post = postAsync?.asData?.value;
    String? rateeUid;
    String? jobIdForRating;
    final showRatingBanner =
        me != null &&
        post != null &&
        post.status == PostStatus.done &&
        post.matchedMechanicUid != null &&
        () {
          final isSell = post.category == PostCategory.sell;
          final raterUid = isSell ? post.matchedMechanicUid! : post.ownerUid;
          rateeUid = isSell ? post.ownerUid : post.matchedMechanicUid!;
          jobIdForRating = post.id;
          return raterUid == me.uid;
        }();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatHeader(
        otherUid: otherUid,
        onBack: _onBack,
        onOverflow: () => _showOverflow(otherUid),
      ),
      body: Column(
        children: [
          if (showRatingBanner)
            _RatingBanner(
              onTap: () => _openRatingSheet(
                jobId: jobIdForRating!,
                fromUid: me.uid,
                toUid: rateeUid!,
              ),
            ),
          if (post != null)
            _LinkedItemCard(
              post: post,
              onView: () => context.push('/post/${post.id}'),
            ),
          if (_searchOpen)
            _SearchBar(
              controller: _search,
              onChanged: (v) =>
                  ref
                          .read(chatSearchQueryProvider(widget.chatId).notifier)
                          .state =
                      v,
              onClose: _closeSearch,
            ),
          Expanded(
            child: messages.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(friendlyError(e))),
              data: (items) {
                final visible = _applySearch(items, searchQuery);
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(20),
                  itemCount: visible.length + (_uploading ? 1 : 0),
                  itemBuilder: (_, i) {
                    if (_uploading && i == visible.length) {
                      return const _UploadingBubble();
                    }
                    final m = visible[i];
                    final showDate =
                        i == 0 || !_sameDay(visible[i - 1].sentAt, m.sentAt);
                    final bubble = m.isSystem
                        ? _SystemMessageBubble(
                            message: m,
                            onLongPress: () => _showSystemMessageActions(m),
                          )
                        : _MessageBubble(
                            message: m,
                            mine: m.senderUid == me?.uid,
                            myUid: me?.uid,
                            onTapImage: _openImageViewer,
                            onLongPress: me == null
                                ? null
                                : () => _showMessageActions(m, me.uid),
                          );
                    if (!showDate) return bubble;
                    return Column(
                      children: [
                        _DateSeparator(date: m.sentAt),
                        bubble,
                      ],
                    );
                  },
                );
              },
            ),
          ),
          if (_replyingTo != null)
            _ReplyBanner(
              message: _replyingTo!,
              preview: _previewOf(_replyingTo!),
              onCancel: () => setState(() => _replyingTo = null),
            ),
          if (_editing != null)
            _EditBanner(
              onCancel: () => setState(() {
                _editing = null;
                _input.clear();
              }),
            ),
          SafeArea(
            top: false,
            child: Container(
              decoration: const BoxDecoration(color: ChatColors.cardBg),
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_pendingImage != null && _pendingImageBytes != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Stack(
                        alignment: Alignment.topRight,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Image.memory(
                              _pendingImageBytes!,
                              width: 80,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          ),
                          Semantics(
                            button: true,
                            label: 'Remove image',
                            child: GestureDetector(
                              onTap: _clearPendingImage,
                              child: Container(
                                width: 22,
                                height: 22,
                                margin: const EdgeInsets.all(4),
                                decoration: const BoxDecoration(
                                  color: AppColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: AppColors.primaryOn,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: ChatColors.inputBg,
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(color: ChatColors.inputBorder),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x0D000000),
                          offset: Offset(0, 1),
                          blurRadius: 1,
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Semantics(
                            button: true,
                            label: 'Attach image',
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap:
                                  (_uploading ||
                                      blocked ||
                                      _editing != null ||
                                      _pendingImage != null)
                                  ? null
                                  : _attachImage,
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.attach_file,
                                  color: ChatColors.muted,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextField(
                              controller: _input,
                              minLines: 1,
                              maxLines: 4,
                              enabled: !blocked,
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _send(),
                              style: ChatTypography.bubbleBody,
                              decoration: InputDecoration(
                                hintText: blocked
                                    ? 'You blocked this user — unblock to chat'
                                    : (_editing != null
                                          ? 'Edit your message…'
                                          : 'Message…'),
                                hintStyle: ChatTypography.inputPlaceholder,
                                isCollapsed: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                  horizontal: 12,
                                ),
                                border: InputBorder.none,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Semantics(
                            button: true,
                            label: _editing != null
                                ? 'Save edit'
                                : 'Send message',
                            child: Material(
                              color: blocked
                                  ? ChatColors.muted
                                  : ChatColors.sendButton,
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: blocked ? null : _send,
                                child: SizedBox(
                                  width: 40,
                                  height: 40,
                                  child: Icon(
                                    _editing != null ? Icons.check : Icons.send,
                                    color: Colors.white,
                                    size: 18,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar({
    required this.controller,
    required this.onChanged,
    required this.onClose,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.search, color: AppColors.textMuted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              autofocus: true,
              onChanged: onChanged,
              style: AppTypography.bodyL,
              decoration: InputDecoration(
                hintText: 'Search messages',
                hintStyle: AppTypography.bodyM,
                isCollapsed: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
                border: InputBorder.none,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Close search',
            child: IconButton(
              icon: const Icon(Icons.close, size: 20),
              onPressed: onClose,
              tooltip: 'Close search',
            ),
          ),
        ],
      ),
    );
  }
}

class _ReplyBanner extends StatelessWidget {
  const _ReplyBanner({
    required this.message,
    required this.preview,
    required this.onCancel,
  });

  final Message message;
  final String preview;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surface,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          Container(
            width: 3,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Replying to message',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyM,
                ),
              ],
            ),
          ),
          Semantics(
            button: true,
            label: 'Cancel reply',
            child: IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: onCancel,
              tooltip: 'Cancel reply',
            ),
          ),
        ],
      ),
    );
  }
}

class _EditBanner extends StatelessWidget {
  const _EditBanner({required this.onCancel});

  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.softPink,
      padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.edit_outlined, size: 18, color: AppColors.error),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Editing message',
              style: AppTypography.bodyM.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'Cancel edit',
            child: IconButton(
              icon: const Icon(Icons.close, size: 18, color: AppColors.error),
              onPressed: onCancel,
              tooltip: 'Cancel edit',
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.myUid,
    required this.onTapImage,
    required this.onLongPress,
  });

  final Message message;
  final bool mine;
  final String? myUid;
  final ValueChanged<String> onTapImage;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final deleted = m.deleted;
    final imageOnly = m.imageUrl != null && m.text.isEmpty && !deleted;
    final seen = mine && m.readBy.length > 1;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.7,
        ),
        child: GestureDetector(
          onLongPress: onLongPress,
          child: Column(
            crossAxisAlignment: mine
                ? CrossAxisAlignment.end
                : CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 4),
                padding: imageOnly
                    ? const EdgeInsets.all(4)
                    : const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                  color: mine
                      ? ChatColors.outgoingBubble
                      : ChatColors.incomingBubble,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(mine ? 16 : 4),
                    topRight: const Radius.circular(16),
                    bottomLeft: const Radius.circular(16),
                    bottomRight: Radius.circular(mine ? 4 : 16),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: mine
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    if (m.replyToPreview != null && !deleted)
                      _ReplyQuote(preview: m.replyToPreview!, mine: mine),
                    if (m.imageUrl != null && !deleted)
                      Semantics(
                        button: true,
                        label: 'Open photo',
                        child: GestureDetector(
                          onTap: () => onTapImage(m.imageUrl!),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: CachedNetworkImage(
                              imageUrl: m.imageUrl!,
                              width: 220,
                              fit: BoxFit.cover,
                              placeholder: (_, _) => Container(
                                width: 220,
                                height: 220,
                                color: AppColors.surfaceAlt,
                                alignment: Alignment.center,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              errorWidget: (_, _, _) => Container(
                                width: 220,
                                height: 120,
                                color: AppColors.surfaceAlt,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.broken_image_outlined,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (deleted)
                      Padding(
                        padding: m.imageUrl != null
                            ? const EdgeInsets.fromLTRB(10, 0, 10, 0)
                            : EdgeInsets.zero,
                        child: Text(
                          'Message deleted',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: mine
                                ? Colors.white.withValues(alpha: 0.7)
                                : ChatColors.muted,
                          ),
                        ),
                      )
                    else if (m.text.isNotEmpty) ...[
                      if (m.imageUrl != null) const SizedBox(height: 6),
                      Padding(
                        padding: m.imageUrl != null
                            ? const EdgeInsets.fromLTRB(10, 0, 10, 0)
                            : EdgeInsets.zero,
                        child: Text(
                          m.text,
                          style: mine
                              ? ChatTypography.bubbleBodyOnDark
                              : ChatTypography.bubbleBody,
                        ),
                      ),
                    ],
                    Padding(
                      padding: m.imageUrl != null && !deleted
                          ? const EdgeInsets.fromLTRB(10, 4, 10, 6)
                          : const EdgeInsets.only(top: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat.Hm().format(m.sentAt),
                            style: ChatTypography.timestamp.copyWith(
                              color: mine
                                  ? Colors.white.withValues(alpha: 0.7)
                                  : ChatColors.muted,
                            ),
                          ),
                          if (m.editedAt != null && !deleted) ...[
                            const SizedBox(width: 4),
                            Text(
                              '(edited)',
                              style: ChatTypography.timestamp.copyWith(
                                color: mine
                                    ? Colors.white.withValues(alpha: 0.7)
                                    : ChatColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (mine && !deleted)
                Padding(
                  padding: const EdgeInsets.only(top: 2, right: 4),
                  child: Text(
                    seen ? 'Seen ✓✓' : 'Sent',
                    style: AppTypography.caption.copyWith(
                      color: seen ? AppColors.primary : AppColors.textMuted,
                      fontWeight: seen ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReplyQuote extends StatelessWidget {
  const _ReplyQuote({required this.preview, required this.mine});

  final String preview;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final accent = mine
        ? AppColors.primaryOn.withValues(alpha: 0.8)
        : AppColors.primary;
    final body = mine
        ? AppColors.primaryOn.withValues(alpha: 0.85)
        : AppColors.textMuted;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 6),
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: accent, width: 3)),
        color: mine
            ? AppColors.primaryOn.withValues(alpha: 0.10)
            : AppColors.background,
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(6),
          bottomRight: Radius.circular(6),
        ),
      ),
      child: Text(
        preview,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTypography.caption.copyWith(color: body),
      ),
    );
  }
}

class _ChatHeader extends ConsumerWidget implements PreferredSizeWidget {
  const _ChatHeader({
    required this.otherUid,
    required this.onBack,
    required this.onOverflow,
  });

  final String? otherUid;
  final VoidCallback onBack;
  final VoidCallback onOverflow;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = otherUid != null
        ? ref.watch(profileByUidProvider(otherUid!))
        : null;
    final profile = profileAsync?.asData?.value;
    final iconData = profile == null
        ? Icons.person_outline
        : kAvatarIcons
              .firstWhere(
                (a) => a.id == profile.avatarId,
                orElse: () => kAvatarIcons.first,
              )
              .icon;
    final displayName = profile?.displayName ?? 'Chat';
    final roleLabel = profile?.role.name.toUpperCase() ?? '';

    final rating = profile != null && profile.ratingCount > 0
        ? profile.avgRating
        : null;
    return Container(
      color: ChatColors.cardBg,
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: 'Back',
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack,
                child: const SizedBox(
                  width: 40,
                  height: 40,
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    size: 16,
                    color: ChatColors.text,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              button: otherUid != null,
              label: otherUid != null ? 'View $displayName profile' : null,
              child: InkWell(
                onTap: otherUid == null
                    ? null
                    : () => context.push('/profile/$otherUid'),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: ChatColors.inputBg,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: const Color(0xFFE5E7EB),
                          width: 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        iconData,
                        size: 22,
                        color: ChatColors.outgoingBubble,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ChatTypography.headerName,
                          ),
                          if (rating != null)
                            Row(
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 12,
                                  color: ChatColors.rating,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: ChatTypography.rating,
                                ),
                              ],
                            )
                          else if (roleLabel.isNotEmpty)
                            Text(
                              roleLabel,
                              style: ChatTypography.timestamp.copyWith(
                                color: ChatColors.muted,
                                letterSpacing: 0.5,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: 'More options',
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onOverflow,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.more_vert, color: ChatColors.text, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

class _DateSeparator extends StatelessWidget {
  const _DateSeparator({required this.date});
  final DateTime date;

  String _label() {
    final now = DateTime.now();
    if (_sameDay(now, date)) return 'TODAY';
    final yesterday = now.subtract(const Duration(days: 1));
    if (_sameDay(yesterday, date)) return 'YESTERDAY';
    return DateFormat('EEEE, d MMM').format(date).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ChatColors.dateSeparatorBg,
            borderRadius: BorderRadius.circular(9999),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(_label(), style: ChatTypography.dateSeparator),
          ),
        ),
      ),
    );
  }
}

class _SystemMessageBubble extends StatelessWidget {
  const _SystemMessageBubble({
    required this.message,
    required this.onLongPress,
  });

  final Message message;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.85,
        ),
        child: Semantics(
          label: 'System message',
          child: GestureDetector(
            onLongPress: onLongPress,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surfaceAlt,
                borderRadius: BorderRadius.circular(9999),
              ),
              child: Text(
                message.text,
                textAlign: TextAlign.center,
                style: AppTypography.bodyS.copyWith(color: AppColors.textMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UploadingBubble extends StatelessWidget {
  const _UploadingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.primary,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(16),
            topRight: Radius.circular(16),
            bottomLeft: Radius.circular(16),
            bottomRight: Radius.circular(4),
          ),
          boxShadow: AppColors.cardShadow,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.primaryOn),
              ),
            ),
            const SizedBox(width: 10),
            Text(
              'Uploading…',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.primaryOn,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinkedItemCard extends StatelessWidget {
  const _LinkedItemCard({required this.post, required this.onView});
  final dynamic post;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final title = post.title as String;
    final priceMin = (post.priceMin as num).toDouble();
    final priceMax = (post.priceMax as num).toDouble();
    final priceLabel = priceMin == priceMax
        ? '\$${priceMin.toStringAsFixed(0)}'
        : '\$${priceMin.toStringAsFixed(0)}–${priceMax.toStringAsFixed(0)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC1C8C2)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D032416),
              offset: Offset(0, 4),
              blurRadius: 10,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(17),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EEE3),
                  borderRadius: BorderRadius.circular(8),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.smartphone_outlined,
                  color: Color(0xFF244535),
                  size: 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        height: 20 / 14,
                        letterSpacing: 0.14,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF1C1C15),
                      ),
                    ),
                    Text(
                      priceLabel,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        height: 16 / 12,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF424843),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              InkWell(
                onTap: onView,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 6,
                  ),
                  child: Text(
                    'View',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      height: 20 / 14,
                      letterSpacing: 0.14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF032416),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingBanner extends StatelessWidget {
  const _RatingBanner({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.accent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              const Icon(
                Icons.star_rounded,
                color: AppColors.accentOn,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Job complete — leave a rating',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accentOn,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.accentOn,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishJobPinDialog extends ConsumerStatefulWidget {
  const _FinishJobPinDialog({required this.create});
  final bool create;

  @override
  ConsumerState<_FinishJobPinDialog> createState() =>
      _FinishJobPinDialogState();
}

class _FinishJobPinDialogState extends ConsumerState<_FinishJobPinDialog> {
  String _entry = '';
  String? _error;

  Future<void> _onDigit(int d) async {
    if (_entry.length >= 6) return;
    setState(() {
      _entry = '$_entry$d';
      _error = null;
    });
    if (_entry.length != 6) return;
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

  void _onBack() {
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
            NumericKeypad(onDigit: _onDigit, onBackspace: _onBack),
          ],
        ),
      ),
    );
  }
}
