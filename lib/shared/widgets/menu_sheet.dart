import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import '../../features/auth/presentation/auth_providers.dart';
import 'bottom_sheet_modal.dart';

Future<void> showMenuSheet(BuildContext context) {
  return showAppBottomSheet(
    context: context,
    title: 'Menu',
    child: const _MenuBody(),
  );
}

class _MenuBody extends ConsumerWidget {
  const _MenuBody();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _item(context, Icons.person, 'Profile', AppRoutes.profile),
        _item(context, Icons.work_outline, 'Jobs', AppRoutes.jobs),
        _item(context, Icons.chat_bubble_outline, 'Chats', AppRoutes.chats),
        _item(
          context,
          Icons.leaderboard,
          'Leaderboard',
          AppRoutes.ecoLeaderboard,
        ),
        _item(context, Icons.flag_outlined, 'Report', AppRoutes.report),
        const Divider(),
        ListTile(
          leading: const Icon(Icons.logout, color: AppColors.error),
          title: Text(
            'Sign out',
            style: AppTypography.bodyL.copyWith(color: AppColors.error),
          ),
          onTap: () async {
            Navigator.of(context).pop();
            await ref.read(authRepositoryProvider).signOut();
          },
        ),
        const SizedBox(height: AppSpacing.s),
      ],
    );
  }

  Widget _item(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(label, style: AppTypography.bodyL),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        Navigator.of(context).pop();
        context.push(route);
      },
    );
  }
}
