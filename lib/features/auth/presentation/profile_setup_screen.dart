import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import 'onboarding_controller.dart';

class ProfileSetupScreen extends ConsumerStatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  ConsumerState<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends ConsumerState<ProfileSetupScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _city = TextEditingController();
  final _bio = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final draft = ref.read(onboardingControllerProvider);
    _name.text = draft.displayName;
    _email.text = draft.email;
    _city.text = draft.city;
    _bio.text = draft.bio;
    _password.text = draft.password;
    _confirm.text = draft.confirmPassword;
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _city.dispose();
    _bio.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _onDone() {
    if (!_form.currentState!.validate()) return;
    ref
        .read(onboardingControllerProvider.notifier)
        .updateProfile(
          displayName: _name.text.trim(),
          email: _email.text.trim(),
          city: _city.text.trim(),
          bio: _bio.text.trim(),
          password: _password.text,
          confirmPassword: _confirm.text,
        );
    context.go(AppRoutes.onboardingRole);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingControllerProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: AppSpacing.xxl),
                const BackArrowButton(),
                const SizedBox(height: AppSpacing.xxl),
                Text('What should we call you?', style: AppTypography.displayL),
                const SizedBox(height: AppSpacing.m),
                Text(
                  'This is how the rest of Refix will see you. You can change everything later.',
                  style: AppTypography.bodyM,
                ),
                const SizedBox(height: AppSpacing.xxxl),
                AvatarIconPicker(
                  selectedId: draft.avatarId,
                  onSelected: (id) => ref
                      .read(onboardingControllerProvider.notifier)
                      .updateProfile(avatarId: id),
                ),
                const SizedBox(height: AppSpacing.xxl),
                LabeledTextField(
                  label: 'Username',
                  controller: _name,
                  hint: 'Mira K.',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'Email',
                  controller: _email,
                  hint: 'mira@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    if (!s.contains('@') || !s.contains('.')) {
                      return 'Enter a valid email';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'City',
                  controller: _city,
                  hint: 'London',
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'Bio',
                  controller: _bio,
                  maxLines: 4,
                  minLines: 3,
                  hint: 'A line or two about you',
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'Password',
                  controller: _password,
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 chars' : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'Confirm Password',
                  controller: _confirm,
                  obscure: true,
                  validator: (v) =>
                      v != _password.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: AppSpacing.xxl),
                PrimaryButton(label: 'Done', onPressed: _onDone),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
