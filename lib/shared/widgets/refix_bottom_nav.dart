import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum RefixTab { feed, chats, post, leaderboard, profile }

class RefixBottomNav extends StatelessWidget {
  const RefixBottomNav({
    super.key,
    required this.current,
    required this.onTap,
    required this.onPost,
  });

  final RefixTab current;
  final ValueChanged<RefixTab> onTap;
  final VoidCallback onPost;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 75,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: Container(
                color: AppColors.surface,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 13,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _NavItem(
                            icon: Icons.search,
                            label: 'Feed',
                            active: current == RefixTab.feed,
                            onTap: () => onTap(RefixTab.feed),
                          ),
                          _NavItem(
                            icon: Icons.chat_bubble_outline,
                            label: 'Chats',
                            active: current == RefixTab.chats,
                            onTap: () => onTap(RefixTab.chats),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 75),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _NavItem(
                            icon: Icons.leaderboard_outlined,
                            label: 'Leaderboard',
                            active: current == RefixTab.leaderboard,
                            onTap: () => onTap(RefixTab.leaderboard),
                          ),
                          _NavItem(
                            icon: Icons.person_outline,
                            label: 'Profile',
                            active: current == RefixTab.profile,
                            onTap: () => onTap(RefixTab.profile),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              top: -18,
              child: Center(
                child: Container(
                  width: 75,
                  height: 75,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Material(
                    color: AppColors.accent,
                    shape: const CircleBorder(),
                    elevation: 4,
                    shadowColor: const Color(0x33000000),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onPost,
                      child: const SizedBox(
                        width: 50,
                        height: 50,
                        child: Icon(
                          Icons.add,
                          color: AppColors.accentOn,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = active ? AppColors.primary : AppColors.textMuted;
    return Semantics(
      button: true,
      selected: active,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 50,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 24),
              const SizedBox(height: 4),
              Text(
                label,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
