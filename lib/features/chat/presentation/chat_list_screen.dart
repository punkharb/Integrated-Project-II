import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/domain/profile.dart';
import '../../profile/presentation/profile_providers.dart';
import '../domain/chat.dart';
import 'chat_providers.dart';

String _relativeTime(DateTime t) {
  final now = DateTime.now();
  final diff = now.difference(t);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes} min';
  if (diff.inHours < 24) return DateFormat.Hm().format(t);
  if (diff.inDays == 1) return 'yesterday';
  if (diff.inDays < 7) return '${diff.inDays}d';
  return DateFormat.MMMd().format(t);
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
      appBar: const AppBrandHeader(),
      body: SafeArea(
        top: false,
        child: chats.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (items) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.chat_bubble_outline,
                        size: 56,
                        color: AppColors.textMuted,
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
            return ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: items.length,
              separatorBuilder: (_, _) => Container(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                height: 1,
                color: const Color(0x4DC1C8C2),
              ),
              itemBuilder: (_, i) {
                final c = items[i];
                final otherUid = c.participants.firstWhere(
                  (p) => p != uid,
                  orElse: () => '?',
                );
                return _ChatTile(
                  key: ValueKey(c.id),
                  chat: c,
                  otherUid: otherUid,
                );
              },
            );
          },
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

class _ChatTile extends ConsumerWidget {
  const _ChatTile({super.key, required this.chat, required this.otherUid});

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

    return Dismissible(
      key: ValueKey(chat.id),
      direction: DismissDirection.endToStart,
      background: Container(
        color: Colors.red,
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
              'This will permanently delete your chat with $displayName and all '
              'its messages. This cannot be undone.',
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
                  style: TextStyle(color: Colors.red),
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
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 8,
          ),
          onTap: () => context.push('/chat/${chat.id}'),
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.ecoGreen,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primary, width: 1.5),
            ),
            alignment: Alignment.center,
            child: Icon(avatar.icon, color: AppColors.primary, size: 22),
          ),
          title: Text(
            displayName,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
          subtitle: Text(
            chat.lastMessage.isEmpty ? 'Start chatting…' : chat.lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodyM,
          ),
          trailing: Text(
            _relativeTime(chat.lastMessageAt),
            style: AppTypography.caption,
          ),
        ),
      ),
    );
  }
}
