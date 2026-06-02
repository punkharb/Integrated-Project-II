import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/observability/log.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/widgets/widgets.dart';
import '../../auth/domain/user_role.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../auth/presentation/onboarding_controller.dart';
import '../../eco/domain/eco_impact.dart';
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
  Set<String> _specialities = <String>{};

  // Privacy preferences — default visible until hydrated from the profile.
  bool _showHistory = true;
  bool _showDealsCount = true;
  bool _showBadges = true;

  // Snapshot of the initial state so Discard knows when to prompt.
  String _initName = '';
  String _initCity = '';
  String _initBio = '';
  String _initAvatarId = 'food';
  Set<String> _initSpecialities = <String>{};
  bool _initShowHistory = true;
  bool _initShowDealsCount = true;
  bool _initShowBadges = true;

  // The auth/profile streams may still be resolving when this screen first
  // builds — seeding once in initState then left the fields blank. Instead we
  // seed lazily in build() the first time each source resolves, guarded by
  // these flags so we never clobber the user's in-progress edits on rebuild.
  bool _seededUser = false;
  bool _seededProfile = false;

  bool _busy = false;
  String? _error;
  String? _info;

  @override
  void dispose() {
    _name.dispose();
    _city.dispose();
    _bio.dispose();
    super.dispose();
  }

  bool get _dirty {
    if (_name.text != _initName) return true;
    if (_city.text != _initCity) return true;
    if (_bio.text != _initBio) return true;
    if (_avatarId != _initAvatarId) return true;
    if (_specialities.length != _initSpecialities.length) return true;
    if (!_specialities.containsAll(_initSpecialities)) return true;
    if (_showHistory != _initShowHistory) return true;
    if (_showDealsCount != _initShowDealsCount) return true;
    if (_showBadges != _initShowBadges) return true;
    return false;
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = null;
      _info = null;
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
          specialities: me.role == UserRole.mechanic
              ? _specialities.toList()
              : null,
          showHistory: _showHistory,
          showDealsCount: _showDealsCount,
          showBadges: _showBadges,
        );
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) {
        setState(() {
          _busy = false;
          _info = 'Saved';
        });
        context.pop();
      },
    );
  }

  Future<void> _openChangePasswordDialog() async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePasswordDialog(),
    );
    if (!mounted) return;
    if (changed == true) {
      setState(() => _info = 'Password updated');
    }
  }

  Future<void> _openChangePinDialog() async {
    final updated = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _ChangePinDialog(),
    );
    if (!mounted) return;
    if (updated == true) {
      setState(() => _info = 'PIN updated');
    }
  }

  Future<void> _discard() async {
    if (!_dirty) {
      context.pop();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('Your edits won\'t be saved.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(authStateProvider).asData?.value;

    // Seed the editable fields the first time each data source resolves.
    // build() re-runs when the streams emit, so the boxes fill in as soon as
    // the data is available instead of staying blank when this screen opens
    // before auth/profile have loaded. Guard flags prevent overwriting edits.
    if (me != null && !_seededUser) {
      _name.text = me.displayName;
      _city.text = me.city;
      _bio.text = me.bio;
      _avatarId = me.avatarId;
      _initName = me.displayName;
      _initCity = me.city;
      _initBio = me.bio;
      _initAvatarId = me.avatarId;
      _seededUser = true;
    }
    final profile = me == null
        ? null
        : ref.watch(profileByUidProvider(me.uid)).asData?.value;
    if (profile != null && !_seededProfile) {
      _specialities = profile.specialities.toSet();
      _initSpecialities = {..._specialities};
      _showHistory = profile.showHistory;
      _showDealsCount = profile.showDealsCount;
      _showBadges = profile.showBadges;
      _initShowHistory = profile.showHistory;
      _initShowDealsCount = profile.showDealsCount;
      _initShowBadges = profile.showBadges;
      _seededProfile = true;
    }

    final isMechanic = me?.role == UserRole.mechanic;
    // Route every exit — top-bar back, system back gesture — through the
    // discard-confirmation flow so in-progress edits aren't lost silently.
    // canPop stays false; _discard() pops explicitly (which PopScope doesn't
    // block) once there's nothing unsaved or the user confirms.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _discard();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppTopBar(title: 'Edit profile', onBack: _discard),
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
              if (isMechanic) ...[
                const SizedBox(height: AppSpacing.xl),
                Text('Speciality', style: AppTypography.headingM),
                const SizedBox(height: AppSpacing.s),
                Text(
                  'Pick the categories you can fix.',
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: AppSpacing.m),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kMechanicSpecialityCatalog.map((s) {
                    final id = s['id']!;
                    final on = _specialities.contains(id);
                    return ChoiceChip(
                      label: Text(s['label']!),
                      selected: on,
                      onSelected: (_) {
                        setState(() {
                          if (on) {
                            _specialities.remove(id);
                          } else {
                            _specialities.add(id);
                          }
                        });
                      },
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
                ),
                const SizedBox(height: AppSpacing.xl),
                Text('Portfolio', style: AppTypography.headingM),
                const SizedBox(height: AppSpacing.s),
                Text(
                  'Show customers your best work. Up to 5 photos.',
                  style: AppTypography.bodyS,
                ),
                const SizedBox(height: AppSpacing.m),
                if (me != null) _PortfolioSection(uid: me.uid),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text('Privacy', style: AppTypography.headingM),
              const SizedBox(height: AppSpacing.s),
              Text(
                'Choose what other people can see on your profile.',
                style: AppTypography.bodyS,
              ),
              const SizedBox(height: AppSpacing.m),
              _PrivacyToggle(
                label: 'Show my history',
                value: _showHistory,
                onChanged: (v) => setState(() => _showHistory = v),
              ),
              const SizedBox(height: AppSpacing.s),
              _PrivacyToggle(
                label: 'Show how many deals I\'ve done',
                value: _showDealsCount,
                onChanged: (v) => setState(() => _showDealsCount = v),
              ),
              const SizedBox(height: AppSpacing.s),
              _PrivacyToggle(
                label: 'Show my badges',
                value: _showBadges,
                onChanged: (v) => setState(() => _showBadges = v),
              ),
              const SizedBox(height: AppSpacing.xl),
              Text('Security', style: AppTypography.headingM),
              const SizedBox(height: AppSpacing.m),
              _NavRowCompact(
                icon: Icons.password_outlined,
                label: 'Change password',
                onTap: _openChangePasswordDialog,
              ),
              const SizedBox(height: AppSpacing.s),
              _NavRowCompact(
                icon: Icons.lock_outline,
                label: 'Change PIN',
                onTap: _openChangePinDialog,
              ),
              // Debug-only Crashlytics smoke-test rows. Stripped from release
              // builds via kDebugMode so they never ship to users.
              if (kDebugMode) ...[
                const SizedBox(height: AppSpacing.s),
                _NavRowCompact(
                  icon: Icons.bug_report_outlined,
                  label: 'Debug: test crash (fatal)',
                  onTap: () {
                    Log.error(
                      'Manual test crash',
                      error: Exception('test-crash'),
                      stackTrace: StackTrace.current,
                      fatal: true,
                    );
                  },
                ),
                const SizedBox(height: AppSpacing.s),
                _NavRowCompact(
                  icon: Icons.warning_amber_outlined,
                  label: 'Debug: log non-fatal',
                  onTap: () {
                    Log.error(
                      'Manual non-fatal log',
                      error: Exception('test-nonfatal'),
                      stackTrace: StackTrace.current,
                      fatal: false,
                    );
                    if (mounted) {
                      setState(() => _info = 'Non-fatal logged to Crashlytics');
                    }
                  },
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.l),
                Text(
                  _error!,
                  style: AppTypography.bodyM.copyWith(color: AppColors.error),
                ),
              ],
              if (_info != null) ...[
                const SizedBox(height: AppSpacing.l),
                Text(
                  _info!,
                  style: AppTypography.bodyM.copyWith(color: AppColors.primary),
                ),
              ],
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: [
                  Expanded(
                    child: SecondaryButton(
                      label: 'Discard',
                      onPressed: _discard,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.m),
                  Expanded(
                    child: PrimaryButton(
                      label: 'Save',
                      loading: _busy,
                      onPressed: _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChangePinDialog extends ConsumerStatefulWidget {
  const _ChangePinDialog();

  @override
  ConsumerState<_ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends ConsumerState<_ChangePinDialog> {
  /// Two-phase flow: first enter current PIN (or skip when none set), then
  /// enter the new PIN.
  bool _verifiedOrFresh = false;
  bool _checking = true;
  String _entry = '';
  String? _error;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    final pinSvc = ref.read(pinServiceProvider);
    final has = await pinSvc.hasPin();
    if (!mounted) return;
    setState(() {
      _verifiedOrFresh = !has;
      _checking = false;
    });
  }

  Future<void> _onDigit(int d) async {
    if (_entry.length >= 6) return;
    setState(() {
      _entry = '$_entry$d';
      _error = null;
    });
    if (_entry.length != 6) return;

    final pinSvc = ref.read(pinServiceProvider);
    if (!_verifiedOrFresh) {
      final ok = await pinSvc.verifyPin(_entry);
      if (!mounted) return;
      if (!ok) {
        setState(() {
          _entry = '';
          _error = 'Wrong PIN — try again';
        });
        return;
      }
      setState(() {
        _entry = '';
        _verifiedOrFresh = true;
      });
      return;
    }
    await pinSvc.setPin(_entry);
    if (!mounted) return;
    Navigator.of(context).pop(true);
  }

  void _onBack() {
    if (_entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  @override
  Widget build(BuildContext context) {
    final title = !_verifiedOrFresh
        ? 'Enter current PIN'
        : 'Set new 6-digit PIN';
    final subtitle = !_verifiedOrFresh
        ? 'We need to confirm it\'s really you.'
        : 'Use this PIN for sensitive actions.';
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: _checking
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(title, style: AppTypography.headingM),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColors.textPrimary,
                        ),
                        onPressed: () => Navigator.of(context).pop(false),
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: AppTypography.bodyM,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  PinDots(length: 6, filled: _entry.length),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _error!,
                      style: AppTypography.bodyM.copyWith(
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  NumericKeypad(onDigit: _onDigit, onBackspace: _onBack),
                ],
              ),
      ),
    );
  }
}

class _ChangePasswordDialog extends ConsumerStatefulWidget {
  const _ChangePasswordDialog();

  @override
  ConsumerState<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends ConsumerState<_ChangePasswordDialog> {
  final _currentPw = TextEditingController();
  final _newPw = TextEditingController();
  final _confirmPw = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _currentPw.dispose();
    _newPw.dispose();
    _confirmPw.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_currentPw.text.isEmpty) {
      setState(() => _error = 'Enter your current password');
      return;
    }
    if (_newPw.text.length < 6) {
      setState(() => _error = 'New password must be at least 6 characters');
      return;
    }
    if (_newPw.text != _confirmPw.text) {
      setState(() => _error = 'New passwords do not match');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await ref
        .read(authRepositoryProvider)
        .changePassword(
          currentPassword: _currentPw.text,
          newPassword: _newPw.text,
        );
    if (!mounted) return;
    res.fold(
      (f) => setState(() {
        _busy = false;
        _error = f.message;
      }),
      (_) => Navigator.of(context).pop(true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Change password', style: AppTypography.headingM),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textPrimary),
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).pop(false),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.m),
            LabeledTextField(
              label: 'Current password',
              controller: _currentPw,
              obscure: true,
            ),
            const SizedBox(height: AppSpacing.s),
            LabeledTextField(
              label: 'New password',
              controller: _newPw,
              obscure: true,
            ),
            const SizedBox(height: AppSpacing.s),
            LabeledTextField(
              label: 'Confirm new password',
              controller: _confirmPw,
              obscure: true,
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.s),
              Text(
                _error!,
                style: AppTypography.bodyM.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppSpacing.l),
            PrimaryButton(
              label: 'Update password',
              loading: _busy,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _PrivacyToggle extends StatelessWidget {
  const _PrivacyToggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyL.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Switch(
                value: value,
                onChanged: onChanged,
                activeTrackColor: AppColors.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const int _kMaxPortfolioItems = 5;

class _PortfolioSection extends ConsumerStatefulWidget {
  const _PortfolioSection({required this.uid});
  final String uid;

  @override
  ConsumerState<_PortfolioSection> createState() => _PortfolioSectionState();
}

class _PortfolioSectionState extends ConsumerState<_PortfolioSection> {
  bool _uploading = false;

  Future<void> _pick() async {
    final picker = ImagePicker();
    final file = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 75,
      maxWidth: 1600,
      maxHeight: 1600,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    setState(() => _uploading = true);
    try {
      final res = await ref
          .read(profileRepositoryProvider)
          .addPortfolioItem(uid: widget.uid, bytes: bytes);
      if (!mounted) return;
      res.fold(
        (f) => ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(f.message))),
        (_) {},
      );
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete(String itemId) async {
    final res = await ref
        .read(profileRepositoryProvider)
        .deletePortfolioItem(uid: widget.uid, itemId: itemId);
    if (!mounted) return;
    res.fold(
      (f) => ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(f.message))),
      (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final items = ref.watch(portfolioProvider(widget.uid)).asData?.value ?? [];
    final canAdd = items.length < _kMaxPortfolioItems;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in items)
          _PortfolioTile(url: item.photoUrl, onDelete: () => _delete(item.id)),
        if (canAdd)
          _AddPortfolioTile(onTap: _uploading ? null : _pick, busy: _uploading),
      ],
    );
  }
}

class _PortfolioTile extends StatelessWidget {
  const _PortfolioTile({required this.url, required this.onDelete});
  final String url;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 100,
      height: 100,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: CachedNetworkImage(
              imageUrl: url,
              fit: BoxFit.cover,
              placeholder: (_, _) => Container(color: AppColors.surfaceAlt),
              errorWidget: (_, _, _) => Container(color: AppColors.surfaceAlt),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onDelete,
              child: Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddPortfolioTile extends StatelessWidget {
  const _AddPortfolioTile({required this.onTap, required this.busy});
  final VoidCallback? onTap;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 100,
        height: 100,
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.border),
        ),
        child: Center(
          child: busy
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.add_photo_alternate_outlined, size: 28),
        ),
      ),
    );
  }
}

class _NavRowCompact extends StatelessWidget {
  const _NavRowCompact({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: AppColors.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Row(
            children: [
              Icon(icon, color: AppColors.primary, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyL.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
