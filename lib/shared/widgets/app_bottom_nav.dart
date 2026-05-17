import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';

enum NavTab { feed, jobs, post, chats, profile }

class AppBottomNav extends StatelessWidget {
  const AppBottomNav({super.key, required this.current, required this.onTap});

  final NavTab current;
  final ValueChanged<NavTab> onTap;

  @override
  Widget build(BuildContext context) {
    final items = <_NavItem>[
      _NavItem(NavTab.feed, Icons.search, 'Finds'),
      _NavItem(NavTab.jobs, Icons.work_outline, 'Jobs'),
      _NavItem(NavTab.post, Icons.add_circle_outline, 'Post'),
      _NavItem(NavTab.chats, Icons.chat_bubble_outline, 'Chats'),
      _NavItem(NavTab.profile, Icons.person_outline, 'Profile'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            for (final it in items)
              Expanded(
                child: Semantics(
                  button: true,
                  label: it.label,
                  selected: it.tab == current,
                  child: InkWell(
                    onTap: () => onTap(it.tab),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            it.icon,
                            color: it.tab == current
                                ? AppColors.primary
                                : AppColors.textMuted,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            it.label,
                            style: AppTypography.bodyS.copyWith(
                              color: it.tab == current
                                  ? AppColors.primary
                                  : AppColors.textMuted,
                              fontWeight: it.tab == current
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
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

class _NavItem {
  final NavTab tab;
  final IconData icon;
  final String label;
  const _NavItem(this.tab, this.icon, this.label);
}
