import 'package:dartz/dartz.dart';

class Failure {
  final String message;
  const Failure(this.message);
}

class AppUser {
  final String uid;
  final String email;
  final String role;
  const AppUser({required this.uid, required this.email, required this.role});
}

abstract class AuthRepository {
  Stream<AppUser?> authStateChanges();
  Future<Either<Failure, AppUser>> signInWithEmail(
    String email,
    String password,
  );
  Future<Either<Failure, AppUser>> signUpWithEmail({
    required String email,
    required String password,
    required String role,
  });
  Future<Either<Failure, Unit>> signOut();
}
