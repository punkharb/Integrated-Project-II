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

  const AppUser({
    required this.uid,
    required this.email,
    required this.role,
    this.displayName = '',
    this.avatarId = 'food',
    this.city = '',
    this.bio = '',
  });

  AppUser copyWith({
    String? uid,
    String? email,
    UserRole? role,
    String? displayName,
    String? avatarId,
    String? city,
    String? bio,
  }) => AppUser(
    uid: uid ?? this.uid,
    email: email ?? this.email,
    role: role ?? this.role,
    displayName: displayName ?? this.displayName,
    avatarId: avatarId ?? this.avatarId,
    city: city ?? this.city,
    bio: bio ?? this.bio,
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
}
