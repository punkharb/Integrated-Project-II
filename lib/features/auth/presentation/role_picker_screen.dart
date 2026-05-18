import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/onboarding_scaffold.dart';
import '../../../shared/widgets/primary_button.dart';
import '../../eco/domain/eco_impact.dart';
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

    final isMech = selected == UserRole.mechanic;
    final mustPickSpeciality = isMech && draft.specialities.isEmpty;
    return OnboardingScaffold(
      title: 'How will you use Refix?',
      subtitle: 'Pick your role. Cash on completion only — no in-app payments.',
      bottom: PrimaryButton(
        label: 'Continue',
        onPressed: (selected == null || mustPickSpeciality)
            ? null
            : () => context.go(AppRoutes.onboardingPinSet),
      ),
      child: Column(
        children: [
          _RoleCard(
            title: 'I bring things to fix',
            subtitle: 'Customer — post items, get quotes, accept work.',
            illustration: Icons.handshake_outlined,
            selected: selected == UserRole.customer,
            onTap: () => pick(UserRole.customer),
          ),
          const SizedBox(height: 16),
          _RoleCard(
            title: 'I fix things',
            subtitle: 'Mechanic — discover jobs, quote, complete repairs.',
            illustration: Icons.build_circle_outlined,
            selected: isMech,
            onTap: () => pick(UserRole.mechanic),
          ),
          if (isMech) ...[
            const SizedBox(height: 24),
            Text(
              'What do you fix?',
              style: GoogleFonts.instrumentSerif(
                fontSize: 22,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Pick one or more — customers find you by speciality.',
              style: AppTypography.bodyS,
            ),
            const SizedBox(height: 12),
            _SpecialityChips(
              picked: draft.specialities,
              onToggle: (id) => ref
                  .read(onboardingControllerProvider.notifier)
                  .toggleSpeciality(id),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpecialityChips extends StatelessWidget {
  const _SpecialityChips({required this.picked, required this.onToggle});
  final Set<String> picked;
  final void Function(String id) onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: kMechanicSpecialityCatalog.map((s) {
        final id = s['id']!;
        final on = picked.contains(id);
        return ChoiceChip(
          label: Text(s['label']!),
          selected: on,
          onSelected: (_) => onToggle(id),
          selectedColor: AppColors.accent,
          labelStyle: AppTypography.bodyM.copyWith(
            color: on ? AppColors.accentOn : AppColors.primary,
            fontWeight: on ? FontWeight.w600 : FontWeight.w500,
          ),
          backgroundColor: AppColors.surface,
          shape: RoundedRectangleBorder(
            side: BorderSide(color: AppColors.border),
            borderRadius: BorderRadius.circular(20),
          ),
        );
      }).toList(),
    );
  }
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.illustration,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData illustration;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.surface : AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
          width: selected ? 2 : 1,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.ecoGreen,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(illustration, color: AppColors.primary, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.instrumentSerif(
                        fontSize: 22,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(subtitle, style: AppTypography.bodyM),
                  ],
                ),
              ),
              if (selected)
                const Icon(Icons.check_circle, color: AppColors.primary),
            ],
          ),
        ),
      ),
    );
  }
}
