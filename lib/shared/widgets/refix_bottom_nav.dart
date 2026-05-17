import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum RefixTab { feed, jobs, chats, post, leaderboard, profile }

class RefixBottomNav extends StatelessWidget {
  const RefixBottomNav({
    super.key,
    required this.current,
    required this.onTap,
    required this.onPost,
    this.isMechanic = false,
  });

  final RefixTab current;
  final ValueChanged<RefixTab> onTap;
  final VoidCallback onPost;
  final bool isMechanic;

  @override
  Widget build(BuildContext context) {
    if (isMechanic) return _MechanicNav(current: current, onTap: onTap);
    return _CustomerNav(current: current, onTap: onTap, onPost: onPost);
  }
}

class _CustomerNav extends StatelessWidget {
  const _CustomerNav({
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
        height: 80,
        child: Stack(
          alignment: Alignment.topCenter,
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.surface,
                  border: Border(top: BorderSide(color: AppColors.border)),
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
                    const SizedBox(width: 80),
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
              top: -20,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    shape: BoxShape.circle,
                  ),
                  padding: const EdgeInsets.all(8),
                  child: Material(
                    color: AppColors.accent,
                    shape: const CircleBorder(),
                    elevation: 4,
                    shadowColor: const Color(0x33000000),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onPost,
                      child: const SizedBox(
                        width: 56,
                        height: 56,
                        child: Icon(
                          Icons.add,
                          color: AppColors.accentOn,
                          size: 28,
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

class _MechanicNav extends StatelessWidget {
  const _MechanicNav({required this.current, required this.onTap});
  final RefixTab current;
  final ValueChanged<RefixTab> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        height: 64,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _NavItem(
              icon: Icons.search,
              label: 'Finds',
              active: current == RefixTab.feed,
              onTap: () => onTap(RefixTab.feed),
            ),
            _NavItem(
              icon: Icons.work_outline,
              label: 'Jobs',
              active: current == RefixTab.jobs,
              onTap: () => onTap(RefixTab.jobs),
            ),
            _NavItem(
              icon: Icons.chat_bubble_outline,
              label: 'Chats',
              active: current == RefixTab.chats,
              onTap: () => onTap(RefixTab.chats),
            ),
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
      child: InkResponse(
        onTap: onTap,
        radius: 28,
        child: SizedBox(
          width: 68,
          height: 56,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.visible,
                  softWrap: false,
                  style: AppTypography.caption.copyWith(
                    color: color,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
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
