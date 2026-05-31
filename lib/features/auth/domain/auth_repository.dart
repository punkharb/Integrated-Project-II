import 'package:dartz/dartz.dart';

import 'user_role.dart';

class Failure {
  final String message;
  const Failure(this.message);
}

class AppUser {
  final String uid;
  final String email;
  final UserRole role;
  final String displayName;
  final String avatarId;
  final String city;
  final String bio;

  /// base64url (unpadded) WebAuthn credential ids registered for this user.
  /// Used by the web confirmation gate to authenticate against an existing
  /// passkey instead of re-registering. Empty until the first registration.
  final List<String> webAuthnCredentialIds;

  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.displayName = '',
    this.avatarId = 'food',
    this.city = '',
    this.bio = '',
    this.webAuthnCredentialIds = const [],
  });

  AppUser copyWith({
    String? uid,
    String? email,
    UserRole? role,
    String? displayName,
    String? avatarId,
    String? city,
    String? bio,
    List<String>? webAuthnCredentialIds,
  }) => AppUser(
    uid: uid ?? this.uid,
    email: email ?? this.email,
    role: role ?? this.role,
    displayName: displayName ?? this.displayName,
    avatarId: avatarId ?? this.avatarId,
    city: city ?? this.city,
    bio: bio ?? this.bio,
    webAuthnCredentialIds: webAuthnCredentialIds ?? this.webAuthnCredentialIds,
  );
}

class SignupRequest {
  final String email;
  final String password;
  final String displayName;
  final String avatarId;
  final String city;
  final String bio;
  final UserRole role;
  final List<String> specialities;
  const SignupRequest({
    required this.email,
    required this.password,
    required this.displayName,
    required this.avatarId,
    required this.city,
    required this.bio,
    required this.role,
    this.specialities = const [],
  });
}

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  Future<Either<Failure, AppUser>> signInWithEmail(
    String email,
    String password,
  );
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req);
  Future<Either<Failure, Unit>> signOut();
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Appends a freshly-registered WebAuthn credential id (base64url, unpadded)
  /// to `users/{uid}.webauthnCredentialIds` via `arrayUnion`.
  Future<void> addWebAuthnCredential(String uid, String credentialId);

  /// Creates the Firebase Auth account only (no Firestore doc). Returns the
  /// new user's uid on success. Fails with [Failure] if the email is already
  /// registered (`email-already-in-use`).
  Future<Either<Failure, String>> createAuthUser(String email, String password);

  /// Writes the Firestore user document for an already-authenticated user.
  /// Call this after [createAuthUser] has succeeded and the full profile is
  /// collected (role, avatarId, etc.).
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  );
}
