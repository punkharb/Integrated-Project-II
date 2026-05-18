import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import 'auth_providers.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ref
        .read(authRepositoryProvider)
        .signInWithEmail(_email.text.trim(), _password.text);
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => setState(() => _busy = false),
    );
  }

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: AppSpacing.huge),
                Text('Welcome back', style: AppTypography.displayL),
                const SizedBox(height: AppSpacing.m),
                Text('Sign in to keep fixing.', style: AppTypography.bodyM),
                const SizedBox(height: AppSpacing.xxxl),
                LabeledTextField(
                  label: 'Email',
                  controller: _email,
                  hint: 'you@example.com',
                  keyboardType: TextInputType.emailAddress,
                  autofillHints: const [AutofillHints.email],
                  validator: (v) => (v == null || !v.contains('@'))
                      ? 'Enter a valid email'
                      : null,
                ),
                const SizedBox(height: AppSpacing.xl),
                LabeledTextField(
                  label: 'Password',
                  controller: _password,
                  obscure: true,
                  autofillHints: const [AutofillHints.password],
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Min 6 chars' : null,
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppSpacing.l),
                  Text(
                    _error!,
                    style: AppTypography.bodyM.copyWith(color: AppColors.error),
                  ),
                ],
                const SizedBox(height: AppSpacing.xxl),
                PrimaryButton(
                  label: 'Sign in',
                  loading: _busy,
                  onPressed: _login,
                ),
                const SizedBox(height: AppSpacing.l),
                SecondaryButton(
                  label: 'Create an account',
                  onPressed: () => context.go(AppRoutes.onboardingProfile),
                ),
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
