import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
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
      appBar: const AppTopBar(title: 'Chats', showBack: false),
      body: chats.when(
        data: (items) {
          if (items.isEmpty) {
            return const Center(child: Text('No chats yet.'));
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) =>
                const Divider(color: AppColors.divider, height: 1),
            itemBuilder: (_, i) {
              final c = items[i];
              final other = c.participants.firstWhere(
                (p) => p != uid,
                orElse: () => '',
              );
              return ListTile(
                onTap: () => context.push('/chat/${c.id}'),
                leading: const CircleAvatar(
                  backgroundColor: AppColors.surfaceAlt,
                  child: Icon(Icons.person, color: AppColors.primary),
                ),
                title: Text(other, style: AppTypography.headingM),
                subtitle: Text(
                  c.lastMessage.isEmpty ? '—' : c.lastMessage,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  DateFormat.Hm().format(c.lastMessageAt),
                  style: AppTypography.bodyS,
                ),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
      ),
      bottomNavigationBar: AppBottomNav(
        current: NavTab.chats,
        onTap: (t) {
          switch (t) {
            case NavTab.feed:
              context.go(AppRoutes.home);
            case NavTab.jobs:
              context.go(AppRoutes.jobs);
            case NavTab.post:
              context.push(AppRoutes.postNew);
            case NavTab.chats:
              break;
            case NavTab.profile:
              context.go(AppRoutes.profile);
          }
        },
      ),
    );
  }
}
