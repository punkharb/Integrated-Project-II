import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/avatar_icon_picker.dart';
import '../../../shared/widgets/photo_viewer.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../jobs/domain/job.dart';
import '../../jobs/presentation/job_providers.dart';
import '../../posts/presentation/post_providers.dart';
import '../../profile/presentation/profile_providers.dart';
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
  bool _searchOpen = false;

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
    if (text.isEmpty) return;
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) return;

    // Edit branch: write the edit and clear the banner.
    final editing = _editing;
    if (editing != null) {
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Edit failed: ${failure.message}')),
        );
      }, (_) {});
      return;
    }

    // Send branch (with optional reply).
    final reply = _replyingTo;
    _input.clear();
    setState(() => _replyingTo = null);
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

  Future<void> _attachImage() async {
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) return;
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
    );
    if (file == null) return;
    if (!mounted) return;
    setState(() => _uploading = true);
    try {
      final bytes = await file.readAsBytes();
      final uploader = ref.read(supabasePhotoUploadProvider);
      final url = await uploader.uploadChatImage(
        chatId: widget.chatId,
        uid: me.uid,
        bytes: bytes,
      );
      final res = await ref
          .read(chatRepositoryProvider)
          .sendMessage(
            chatId: widget.chatId,
            senderUid: me.uid,
            text: '',
            imageUrl: url,
          );
      res.fold((failure) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Send failed: ${failure.message}')),
        );
      }, (_) {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(muted ? 'Chat unmuted' : 'Chat muted')),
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

  /// Loads ALL active jobs between the two chat participants (status
  /// `matched` or `in_progress`, either orientation) and presents a picker
  /// sheet. Tapping a row routes to the biometric/dual-confirm gate.
  Future<void> _finishJob(String otherUid) async {
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) return;
    final res = await ref
        .read(jobRepositoryProvider)
        .activeJobsBetween(me.uid, otherUid);
    if (!mounted) return;
    res.fold(
      (failure) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not load jobs: ${failure.message}')),
        );
      },
      (jobs) async {
        await _showFinishJobPicker(jobs);
      },
    );
  }

  /// Bottom-sheet picker for `_finishJob`. Always shown — even for a single
  /// match — so the user explicitly chooses which job to finish.
  Future<void> _showFinishJobPicker(List<Job> jobs) async {
    final picked = await showModalBottomSheet<Job>(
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
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Pick a job to finish',
                  style: AppTypography.headingM,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Both parties must confirm before payment.',
                  style: AppTypography.bodyS.copyWith(
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ),
            if (jobs.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                child: Center(
                  child: Text(
                    'No active jobs to finish',
                    style: AppTypography.bodyM.copyWith(
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: jobs.length,
                  itemBuilder: (_, i) {
                    final j = jobs[i];
                    final price = j.agreedPrice.toStringAsFixed(
                      j.agreedPrice.truncateToDouble() == j.agreedPrice ? 0 : 2,
                    );
                    return Semantics(
                      button: true,
                      label: 'Finish job ${j.title}',
                      child: ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: AppColors.ecoGreen,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.task_outlined,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          j.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodyL.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          '\$$price • ${j.status.label}',
                          style: AppTypography.bodyS.copyWith(
                            color: AppColors.textMuted,
                          ),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: AppColors.textMuted,
                        ),
                        onTap: () => Navigator.pop(sheetCtx, j),
                      ),
                    );
                  },
                ),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (!mounted || picked == null) return;
    context.push('/job/${picked.id}/confirm');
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
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to clear: ${failure.message}')),
      ),
      (_) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chat cleared'))),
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(currentlyBlocked ? 'User unblocked' : 'User blocked'),
      ),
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
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Copied')));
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Copied')));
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
      (failure) => ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: ${failure.message}')),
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

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: _ChatHeader(
        otherUid: otherUid,
        onBack: _onBack,
        onOverflow: () => _showOverflow(otherUid),
      ),
      body: Column(
        children: [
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
              error: (e, _) => Center(child: Text('$e')),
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
                    if (m.isSystem) {
                      return _SystemMessageBubble(
                        message: m,
                        onLongPress: () => _showSystemMessageActions(m),
                      );
                    }
                    final mine = m.senderUid == me?.uid;
                    return _MessageBubble(
                      message: m,
                      mine: mine,
                      myUid: me?.uid,
                      onTapImage: _openImageViewer,
                      onLongPress: me == null
                          ? null
                          : () => _showMessageActions(m, me.uid),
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
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border(top: BorderSide(color: AppColors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: 'Attach image',
                    child: IconButton(
                      onPressed: (_uploading || blocked || _editing != null)
                          ? null
                          : _attachImage,
                      icon: const Icon(
                        Icons.attach_file,
                        color: AppColors.textPrimary,
                      ),
                      tooltip: 'Attach image',
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      enabled: !blocked,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _send(),
                      style: AppTypography.bodyL,
                      decoration: InputDecoration(
                        hintText: blocked
                            ? 'You blocked this user — unblock to chat'
                            : (_editing != null
                                  ? 'Edit your message…'
                                  : 'Type a message…'),
                        hintStyle: AppTypography.bodyM,
                        filled: true,
                        fillColor: AppColors.background,
                        isCollapsed: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(9999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Semantics(
                    button: true,
                    label: _editing != null ? 'Save edit' : 'Send message',
                    child: Material(
                      color: blocked ? AppColors.textMuted : AppColors.primary,
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: blocked ? null : _send,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Icon(
                            _editing != null ? Icons.check : Icons.send,
                            color: AppColors.primaryOn,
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
                    : const EdgeInsets.fromLTRB(14, 10, 14, 8),
                decoration: BoxDecoration(
                  color: mine ? AppColors.primary : AppColors.surface,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(mine ? 16 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 16),
                  ),
                  boxShadow: AppColors.cardShadow,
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
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: mine
                                ? AppColors.primaryOn.withValues(alpha: 0.7)
                                : AppColors.textMuted,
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
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            height: 22 / 15,
                            color: mine
                                ? AppColors.primaryOn
                                : AppColors.textPrimary,
                          ),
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
                            style: AppTypography.caption.copyWith(
                              color: mine
                                  ? AppColors.primaryOn.withValues(alpha: 0.7)
                                  : AppColors.textMuted,
                            ),
                          ),
                          if (m.editedAt != null && !deleted) ...[
                            const SizedBox(width: 4),
                            Text(
                              '(edited)',
                              style: AppTypography.caption.copyWith(
                                color: mine
                                    ? AppColors.primaryOn.withValues(alpha: 0.7)
                                    : AppColors.textMuted,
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

    return Container(
      color: AppColors.background,
      height: 64,
      child: Row(
        children: [
          const SizedBox(width: 8),
          Semantics(
            button: true,
            label: 'Back',
            child: Material(
              color: Colors.transparent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onBack,
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(
                    Icons.arrow_back_ios_new,
                    size: 16,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              button: otherUid != null,
              label: otherUid != null ? 'View $displayName profile' : null,
              child: InkWell(
                onTap: otherUid == null
                    ? null
                    : () => context.push('/profile/$otherUid'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: AppColors.ecoGreen,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.primary,
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          iconData,
                          size: 18,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                height: 20 / 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            if (roleLabel.isNotEmpty)
                              Text(
                                roleLabel,
                                style: AppTypography.caption.copyWith(
                                  color: AppColors.textMuted,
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
          ),
          Semantics(
            button: true,
            label: 'More options',
            child: IconButton(
              onPressed: onOverflow,
              icon: const Icon(Icons.more_vert, color: AppColors.textPrimary),
              tooltip: 'More options',
            ),
          ),
          const SizedBox(width: 4),
        ],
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
