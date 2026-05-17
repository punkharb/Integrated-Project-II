import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../domain/user_role.dart';
import 'onboarding_controller.dart';

class RolePickerScreen extends ConsumerWidget {
  const RolePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingControllerProvider);
    final selected = draft.role;

    void pick(UserRole r) =>
        ref.read(onboardingControllerProvider.notifier).setRole(r);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: AppSpacing.xxl),
              const BackArrowButton(),
              const SizedBox(height: AppSpacing.xxl),
              Text('How will you use Refix?', style: AppTypography.displayL),
              const SizedBox(height: AppSpacing.m),
              Text(
                'Pick your role. Cash on completion only — no payments in app.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: AppSpacing.xxxl),
              _RoleCard(
                title: 'I bring things to fix',
                subtitle: 'Customer — post items, get quotes, accept work.',
                icon: Icons.handshake_outlined,
                selected: selected == UserRole.customer,
                onTap: () => pick(UserRole.customer),
              ),
              const SizedBox(height: AppSpacing.l),
              _RoleCard(
                title: 'I fix things',
                subtitle: 'Mechanic — discover jobs, quote, complete repairs.',
                icon: Icons.build_circle_outlined,
                selected: selected == UserRole.mechanic,
                onTap: () => pick(UserRole.mechanic),
              ),
              const Spacer(),
              PrimaryButton(
                label: 'Continue',
                onPressed: selected == null
                    ? null
                    : () => context.go(AppRoutes.onboardingPinSet),
              ),
              const SizedBox(height: AppSpacing.xl),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      selected: selected,
      child: Material(
        color: selected ? AppColors.surfaceAlt : AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.l),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.l),
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.l),
              border: Border.all(
                color: selected ? AppColors.primary : AppColors.border,
                width: selected ? 2 : 1,
              ),
            ),
            padding: const EdgeInsets.all(AppSpacing.l),
            child: Row(
              children: [
                Icon(icon, size: 32, color: AppColors.primary),
                const SizedBox(width: AppSpacing.l),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTypography.headingM),
                      const SizedBox(height: 4),
                      Text(subtitle, style: AppTypography.bodyM),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
