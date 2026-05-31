import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/avatar_icon_picker.dart';
import '../../../shared/widgets/back_arrow_button.dart';
import '../../../shared/widgets/labeled_text_field.dart';
import 'onboarding_controller.dart';

const _kDoneButtonBg = Color(0xFFC36640);
const _kSubtitleColor = Color(0xFF7B8173);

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
  bool _submitting = false;
  String? _emailError;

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
    _email.addListener(() {
      if (_emailError != null) setState(() => _emailError = null);
    });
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

  Future<void> _onDone() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _emailError = null;
    });
    // Save profile fields into the draft first so createAuthAccount can read
    // the email and password.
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
    final err = await ref
        .read(onboardingControllerProvider.notifier)
        .createAuthAccount();
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _emailError = err;
        _submitting = false;
      });
      return;
    }
    context.go(AppRoutes.onboardingRole);
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(onboardingControllerProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 24),
                BackArrowButton(onTap: () => context.go(AppRoutes.login)),
                const SizedBox(height: 24),
                Text(
                  'What should we call you?',
                  style: GoogleFonts.instrumentSerif(
                    fontSize: 40,
                    height: 40 / 40,
                    letterSpacing: -0.9,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'This is how the rest of Refix will see you. You can change everything later.',
                  style: GoogleFonts.inter(
                    fontSize: 14,
                    height: 26 / 14,
                    color: _kSubtitleColor,
                  ),
                ),
                const SizedBox(height: 32),
                AvatarIconPicker(
                  selectedId: draft.avatarId,
                  onSelected: (id) => ref
                      .read(onboardingControllerProvider.notifier)
                      .updateProfile(avatarId: id),
                ),
                const SizedBox(height: 32),
                LabeledTextField(
                  label: 'Username',
                  controller: _name,
                  hint: 'Mira K.',
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 20),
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
                if (_emailError != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      _emailError!,
                      style: AppTypography.bodyS.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                LabeledTextField(
                  label: 'City',
                  controller: _city,
                  hint: 'London',
                ),
                const SizedBox(height: 20),
                LabeledTextField(
                  label: 'Bio',
                  controller: _bio,
                  maxLines: 4,
                  minLines: 3,
                  hint: 'A line or two about you',
                ),
                const SizedBox(height: 20),
                LabeledTextField(
                  label: 'Password',
                  controller: _password,
                  obscure: true,
                  autofillHints: const [AutofillHints.newPassword],
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 chars' : null,
                ),
                const SizedBox(height: 20),
                LabeledTextField(
                  label: 'Confirm Password',
                  controller: _confirm,
                  obscure: true,
                  validator: (v) =>
                      v != _password.text ? 'Passwords do not match' : null,
                ),
                const SizedBox(height: 40),
                _DoneButton(onPressed: _submitting ? null : _onDone),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DoneButton extends StatelessWidget {
  const _DoneButton({required this.onPressed});
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Done',
      enabled: onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 4),
              blurRadius: 6,
              spreadRadius: -1,
            ),
            BoxShadow(
              color: Color(0x1A000000),
              offset: Offset(0, 2),
              blurRadius: 4,
              spreadRadius: -2,
            ),
          ],
        ),
        child: Material(
          color: _kDoneButtonBg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onPressed,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 20),
              alignment: Alignment.center,
              child: Text(
                'Done',
                style: GoogleFonts.inter(
                  fontSize: 18,
                  height: 28 / 18,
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
