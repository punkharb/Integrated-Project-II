import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/errors/error_messages.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/chat_theme.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../posts/presentation/post_providers.dart';
import '../../profile/domain/profile.dart';
import '../../profile/presentation/profile_providers.dart';
import '../domain/chat.dart';
import 'chat_providers.dart';

String _relativeTime(DateTime t) {
  final now = DateTime.now();
  final diff = now.difference(t);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inHours < 24) return DateFormat.Hm().format(t);
  if (diff.inDays == 1) return 'Yesterday';
  if (diff.inDays < 7) return DateFormat.E().format(t);
  return DateFormat('d MMM').format(t);
}

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = ref.watch(authStateProvider).asData?.value?.uid;
    if (uid == null) {
      return const Scaffold(body: Center(child: Text('Sign in')));
    }
    final chats = ref.watch(chatsProvider(uid));

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              color: AppColors.background,
              height: 64,
              padding: const EdgeInsets.fromLTRB(22, 18, 22, 0),
              alignment: Alignment.centerLeft,
              child: Text(
                'Chat',
                style: GoogleFonts.dmSerifDisplay(
                  fontSize: 36,
                  height: 28 / 36,
                  color: Colors.black,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
            Expanded(
              child: chats.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text(friendlyError(e))),
                data: (items) {
                  if (items.isEmpty) return const _EmptyState();
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final c = items[i];
                      final otherUid = c.participants.firstWhere(
                        (p) => p != uid,
                        orElse: () => '?',
                      );
                      return _ChatCard(
                        key: ValueKey(c.id),
                        chat: c,
                        otherUid: otherUid,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Consumer(
        builder: (_, r, _) {
          final me = r.watch(authStateProvider).asData?.value;
          final isMech = me?.role.id == 'mechanic';
          return RefixBottomNav(
            current: RefixTab.chats,
            isMechanic: isMech,
            onPost: () => context.push(AppRoutes.postNew),
            onTap: (t) {
              switch (t) {
                case RefixTab.feed:
                  context.go(AppRoutes.home);
                case RefixTab.jobs:
                  context.go(AppRoutes.jobs);
                case RefixTab.chats:
                  break;
                case RefixTab.post:
                  context.push(AppRoutes.postNew);
                case RefixTab.leaderboard:
                  context.push(AppRoutes.ecoLeaderboard);
                case RefixTab.profile:
                  context.go(AppRoutes.profile);
              }
            },
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.chat_bubble_outline,
              size: 56,
              color: ChatColors.muted,
            ),
            const SizedBox(height: 12),
            Text(
              'No chats yet',
              style: GoogleFonts.instrumentSerif(
                fontSize: 28,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Conversations show up here once you match.',
              style: AppTypography.bodyM,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatCard extends ConsumerWidget {
  const _ChatCard({super.key, required this.chat, required this.otherUid});

  final Chat chat;
  final String otherUid;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = otherUid == '?'
        ? const AsyncValue<Profile?>.data(null)
        : ref.watch(profileByUidProvider(otherUid));
    final profile = profileAsync.asData?.value;
    final displayName = (profile?.displayName.trim().isNotEmpty ?? false)
        ? profile!.displayName
        : 'Anonymous';
    final avatar = kAvatarIcons.firstWhere(
      (a) => a.id == (profile?.avatarId ?? ''),
      orElse: () => kAvatarIcons.first,
    );

    final post = chat.postId == null
        ? null
        : ref.watch(postByIdProvider(chat.postId!)).asData?.value;
    final postTitle = post?.title;

    final myUid = ref.watch(authStateProvider).asData?.value?.uid;
    final unread = myUid == null
        ? 0
        : ref.watch(unreadCountProvider((chatId: chat.id, uid: myUid)));

    return Dismissible(
      key: ValueKey(chat.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: AppColors.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) async {
        final messenger = ScaffoldMessenger.of(context);
        final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete chat?'),
            content: Text(
              'This will permanently delete your chat with $displayName.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text(
                  'Delete',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            ],
          ),
        );
        if (confirmed != true) return false;
        final res = await ref.read(chatRepositoryProvider).deleteChat(chat.id);
        return res.fold(
          (f) {
            messenger.showSnackBar(
              SnackBar(content: Text('Delete failed: ${f.message}')),
            );
            return false;
          },
          (_) {
            messenger.showSnackBar(
              const SnackBar(content: Text('Chat deleted')),
            );
            return true;
          },
        );
      },
      child: Semantics(
        button: true,
        label: 'Chat with $displayName',
        child: Material(
          color: ChatColors.cardBg,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/chat/${chat.id}'),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Avatar 56x56 bg #F4EFE2 + #E5E7EB border, icon 35
                  Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: ChatColors.inputBg,
                      shape: BoxShape.circle,
                      border: Border.all(color: const Color(0xFFE5E7EB)),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      avatar.icon,
                      size: 28,
                      color: ChatColors.outgoingBubble,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: ChatTypography.headerName,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _relativeTime(chat.lastMessageAt),
                              style: ChatTypography.timestamp.copyWith(
                                color: ChatColors.label,
                              ),
                            ),
                            if (unread > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: Color(0xFFC36640),
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  unread > 9 ? '9+' : '$unread',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    height: 15 / 10,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        if (postTitle != null &&
                            postTitle.trim().isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            postTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              height: 16 / 12,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF244535),
                            ),
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          chat.lastMessage.isEmpty
                              ? 'Start chatting…'
                              : chat.lastMessage,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            height: 24 / 16,
                            color: ChatColors.label,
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
    );
  }
}
