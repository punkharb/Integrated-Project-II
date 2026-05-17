import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/presentation/auth_providers.dart';
import 'profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({super.key});

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _bio = TextEditingController();
  String _avatarId = 'food';
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final me = ref.read(authStateProvider).asData?.value;
    if (me != null) {
      _name.text = me.displayName;
      _city.text = me.city;
      _bio.text = me.bio;
      _avatarId = me.avatarId;
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final me = ref.read(authStateProvider).asData?.value;
    if (me == null) {
      setState(() {
        _busy = false;
        _error = 'Not signed in';
      });
      return;
    }
    final res = await ref
        .read(profileRepositoryProvider)
        .updateProfile(
          uid: me.uid,
          displayName: _name.text.trim(),
          avatarId: _avatarId,
          city: _city.text.trim(),
          bio: _bio.text.trim(),
        );
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => context.pop(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const AppTopBar(title: 'Edit profile'),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AvatarIconPicker(
              selectedId: _avatarId,
              onSelected: (id) => setState(() => _avatarId = id),
            ),
            const SizedBox(height: AppSpacing.xl),
            LabeledTextField(label: 'Username', controller: _name),
            const SizedBox(height: AppSpacing.l),
            LabeledTextField(label: 'City', controller: _city),
            const SizedBox(height: AppSpacing.l),
            LabeledTextField(
              label: 'Bio',
              controller: _bio,
              maxLines: 4,
              minLines: 3,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.l),
              Text(_error!),
            ],
            const SizedBox(height: AppSpacing.xxl),
            PrimaryButton(label: 'Save', loading: _busy, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
