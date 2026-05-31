import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../eco/domain/eco_impact.dart';
import '../domain/user_role.dart';
import 'onboarding_controller.dart';

const _kHeadingColor = Color(0xFF002B41); // role card title
const _kIconContainerBg = Color(0xFFF7F5EE); // icon tile bg
const _kRadioBorderInactive = Color(0xFFF4EFE2); // matches canvas (subtle)
const _kCtaDisabledBg = Color(0xFF8C9C8C); // muted green-grey CTA when idle
const _kCardShadow = BoxShadow(
  color: Color(0x0D000000), // rgba(0,0,0,0.05)
  offset: Offset(0, 1),
  blurRadius: 1,
);

class RolePickerScreen extends ConsumerWidget {
  const RolePickerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final draft = ref.watch(onboardingControllerProvider);
    final selected = draft.role;

    void pick(UserRole r) =>
        ref.read(onboardingControllerProvider.notifier).setRole(r);

    final ctaLabel = switch (selected) {
      UserRole.customer => 'Continue as Customer',
      UserRole.mechanic => 'Continue as Mechanic',
      null => 'Continue as ...',
    };

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Back navigation
              GestureDetector(
                onTap: () => context.go(AppRoutes.onboardingProfile),
                child: const SizedBox(
                  width: 24,
                  height: 24,
                  child: Icon(
                    Icons.arrow_back,
                    size: 24,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              // Header
              Text(
                'How will you use Refix?',
                style: GoogleFonts.instrumentSerif(
                  fontSize: 40,
                  height: 45 / 40,
                  letterSpacing: -0.72,
                  color: Colors.black,
                  fontWeight: FontWeight.w400,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'You can switch roles any time from your profile.',
                style: AppTypography.bodyM,
              ),
              const SizedBox(height: 32),
              // Role cards
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _RoleCard(
                      title: 'Customer',
                      subtitle: 'I have things to sell or repair',
                      illustration: Icons.shopping_bag_outlined,
                      features: const [
                        'Post broken items for sale or repair',
                        'Get AI cost estimates',
                        'Chat with local mechanics',
                      ],
                      selected: selected == UserRole.customer,
                      onTap: () => pick(UserRole.customer),
                    ),
                    const SizedBox(height: 16),
                    _RoleCard(
                      title: 'Mechanic',
                      subtitle: 'I can repair things for others',
                      illustration: Icons.handyman_outlined,
                      features: const [
                        'Browse a feed of repair jobs',
                        'Send quotes & accept work',
                        'Build a reviewed portfolio',
                      ],
                      selected: selected == UserRole.mechanic,
                      onTap: () => pick(UserRole.mechanic),
                    ),
                    if (selected == UserRole.mechanic) ...[
                      const SizedBox(height: 24),
                      _SpecialitiesPicker(
                        picked: draft.specialities,
                        onToggle: (id) => ref
                            .read(onboardingControllerProvider.notifier)
                            .toggleSpeciality(id),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 32),
              _ContinueCta(
                label: ctaLabel,
                enabled: selected != null,
                onPressed: selected == null
                    ? null
                    : () => context.go(AppRoutes.onboardingPinSet),
              ),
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
    required this.illustration,
    required this.features,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData illustration;
  final List<String> features;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          boxShadow: const [_kCardShadow],
        ),
        child: Material(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: selected ? AppColors.primary : Colors.transparent,
                  width: 2,
                ),
              ),
              padding: const EdgeInsets.all(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: _kIconContainerBg,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          illustration,
                          size: 40,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                style: GoogleFonts.inter(
                                  fontSize: 20,
                                  height: 28 / 20,
                                  fontWeight: FontWeight.w700,
                                  color: _kHeadingColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                subtitle,
                                style: AppTypography.bodyS.copyWith(
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.primary
                                : Colors.transparent,
                            border: Border.all(
                              color: selected
                                  ? AppColors.primary
                                  : _kRadioBorderInactive,
                              width: 2,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: selected
                              ? const Icon(
                                  Icons.check,
                                  size: 14,
                                  color: AppColors.primaryOn,
                                )
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 210,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < features.length; i++) ...[
                          if (i > 0) const SizedBox(height: 8),
                          _FeatureItem(text: features[i]),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  const _FeatureItem({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(top: 2),
          child: Icon(Icons.check, size: 12, color: Colors.black),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w400,
              color: Colors.black,
            ),
          ),
        ),
      ],
    );
  }
}

class _ContinueCta extends StatelessWidget {
  const _ContinueCta({
    required this.label,
    required this.enabled,
    required this.onPressed,
  });

  final String label;
  final bool enabled;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bg = enabled ? AppColors.primary : _kCtaDisabledBg;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Opacity(
        opacity: enabled ? 1 : 0.9,
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: enabled ? onPressed : null,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              alignment: Alignment.center,
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 16,
                  height: 24 / 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryOn,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SpecialitiesPicker extends StatelessWidget {
  const _SpecialitiesPicker({required this.picked, required this.onToggle});
  final Set<String> picked;
  final void Function(String id) onToggle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'What do you fix?',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            height: 20 / 14,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: const Color(0xFF1C1C15),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Pick one or more — customers find you by speciality.',
          style: AppTypography.bodyS,
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final s in kMechanicSpecialityCatalog)
              _SpecialityChip(
                label: s['label']!,
                selected: picked.contains(s['id']),
                onTap: () => onToggle(s['id']!),
              ),
          ],
        ),
      ],
    );
  }
}

class _SpecialityChip extends StatelessWidget {
  const _SpecialityChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : AppColors.surface,
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : const Color(0xFFE5E7EB),
        ),
      ),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 16 / 12,
              fontWeight: FontWeight.w600,
              color: selected ? AppColors.primaryOn : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
