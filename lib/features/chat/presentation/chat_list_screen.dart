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
import 'chat_providers.dart';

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
                final other = c.participants.firstWhere(
                  (p) => p != uid,
                  orElse: () => '?',
                );
                return ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  onTap: () => context.push('/chat/${c.id}'),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.ecoGreen,
                      borderRadius: BorderRadius.circular(9999),
                    ),
                    alignment: Alignment.center,
                    child: const Icon(
                      Icons.person,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  title: Text(
                    other,
                    style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  subtitle: Text(
                    c.lastMessage.isEmpty ? 'Start chatting…' : c.lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyM,
                  ),
                  trailing: Text(
                    DateFormat.Hm().format(c.lastMessageAt),
                    style: AppTypography.caption,
                  ),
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
