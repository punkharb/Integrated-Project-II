import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/router/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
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
        const SizedBox(height: 8),
        const Divider(color: Color(0xFFE5E2D8)),
        const SizedBox(height: 8),
        _signOutTile(context, ref),
        const SizedBox(height: AppSpacing.s),
      ],
    );
  }

  Widget _signOutTile(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: Color(0xFFE5E2D8)),
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            Navigator.of(context).pop();
            await ref.read(authRepositoryProvider).signOut();
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
            child: Row(
              children: [
                const Icon(Icons.logout, color: AppColors.error, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Sign out',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      height: 20 / 14,
                      letterSpacing: 0.14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.error,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(
    BuildContext context,
    IconData icon,
    String label,
    String route,
  ) {
    // Figma 35:2360 menu cell — white bg, 18 radius, bottom border #E5E2D8,
    // pt-16 pb-17, Plus Jakarta SemiBold 14/20 0.14 #1C1C15, trailing
    // chevron 12 px.
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        shape: const RoundedRectangleBorder(
          side: BorderSide(color: Color(0xFFE5E2D8)),
          borderRadius: BorderRadius.all(Radius.circular(18)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            Navigator.of(context).pop();
            context.push(route);
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 17),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 20),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      height: 20 / 14,
                      letterSpacing: 0.14,
                      fontWeight: FontWeight.w600,
                      color: const Color(0xFF1C1C15),
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: Color(0xFFC1C8C2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
