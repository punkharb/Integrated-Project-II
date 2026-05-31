import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/pin_service.dart';
import '../domain/auth_repository.dart';
import '../domain/user_role.dart';
import 'auth_providers.dart';

class OnboardingDraft {
  final String displayName;
  final String email;
  final String city;
  final String bio;
  final String password;
  final String confirmPassword;
  final String avatarId;
  final UserRole? role;
  final String pin;
  final Set<String> specialities;

  /// UID set after [OnboardingController.createAuthAccount] succeeds. Empty
  /// means the Firebase Auth user has not been created yet.
  final String uid;

  const OnboardingDraft({
    this.displayName = '',
    this.email = '',
    this.city = '',
    this.bio = '',
    this.password = '',
    this.confirmPassword = '',
    this.avatarId = 'food',
    this.role,
    this.pin = '',
    this.specialities = const {},
    this.uid = '',
  });

  bool get profileComplete =>
      displayName.trim().isNotEmpty &&
      email.trim().contains('@') &&
      password.length >= 6 &&
      password == confirmPassword;

  bool get roleComplete => role != null;
  bool get pinComplete => pin.length == 6;

  OnboardingDraft copyWith({
    String? displayName,
    String? email,
    String? city,
    String? bio,
    String? password,
    String? confirmPassword,
    String? avatarId,
    UserRole? role,
    String? pin,
    Set<String>? specialities,
    String? uid,
  }) => OnboardingDraft(
    displayName: displayName ?? this.displayName,
    email: email ?? this.email,
    city: city ?? this.city,
    bio: bio ?? this.bio,
    password: password ?? this.password,
    confirmPassword: confirmPassword ?? this.confirmPassword,
    avatarId: avatarId ?? this.avatarId,
    role: role ?? this.role,
    pin: pin ?? this.pin,
    specialities: specialities ?? this.specialities,
    uid: uid ?? this.uid,
  );
}

final pinServiceProvider = Provider<PinService>((_) => PinService());

class OnboardingController extends StateNotifier<OnboardingDraft> {
  OnboardingController(this._ref) : super(const OnboardingDraft());

  final Ref _ref;

  void updateProfile({
    String? displayName,
    String? email,
    String? city,
    String? bio,
    String? password,
    String? confirmPassword,
    String? avatarId,
  }) {
    state = state.copyWith(
      displayName: displayName,
      email: email,
      city: city,
      bio: bio,
      password: password,
      confirmPassword: confirmPassword,
      avatarId: avatarId,
    );
  }

  /// Creates the Firebase Auth account and stores the uid in the draft.
  /// Returns an error message on failure (e.g. email-already-in-use), or null
  /// on success. Call this when the user presses Done on the profile screen.
  Future<String?> createAuthAccount() async {
    final result = await _ref
        .read(authRepositoryProvider)
        .createAuthUser(state.email, state.password);
    return result.fold((f) => f.message, (uid) {
      state = state.copyWith(uid: uid);
      return null;
    });
  }

  void setRole(UserRole role) => state = state.copyWith(role: role);

  void setPin(String pin) => state = state.copyWith(pin: pin);

  void toggleSpeciality(String id) {
    final next = {...state.specialities};
    if (!next.add(id)) next.remove(id);
    state = state.copyWith(specialities: next);
  }

  Future<String?> commit() async {
    if (!state.profileComplete) return 'Profile incomplete';
    if (!state.roleComplete) return 'Role not selected';
    if (!state.pinComplete) return 'PIN incomplete';

    final repo = _ref.read(authRepositoryProvider);
    final req = SignupRequest(
      email: state.email,
      password: state.password,
      displayName: state.displayName,
      avatarId: state.avatarId,
      city: state.city,
      bio: state.bio,
      role: state.role!,
      specialities: state.specialities.toList(),
    );

    // If createAuthAccount already created the Firebase Auth user, only write
    // the Firestore doc. Otherwise fall back to the full signUpWithProfile.
    final result = state.uid.isNotEmpty
        ? await repo.writeUserProfile(state.uid, req)
        : await repo.signUpWithProfile(req);

    return result.fold((f) => f.message, (_) async {
      await _ref.read(pinServiceProvider).setPin(state.pin);
      return null;
    });
  }

  void reset() => state = const OnboardingDraft();
}

final onboardingControllerProvider =
    StateNotifierProvider<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );
