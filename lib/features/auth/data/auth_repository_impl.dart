import 'package:dartz/dartz.dart';
import '../domain/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  @override
  Stream<AppUser?> authStateChanges() => const Stream.empty();

  @override
  Future<Either<Failure, AppUser>> signInWithEmail(
    String email,
    String password,
  ) async {
    return const Left(Failure('not implemented'));
  }

  @override
  Future<Either<Failure, AppUser>> signUpWithEmail({
    required String email,
    required String password,
    required String role,
  }) async {
    return const Left(Failure('not implemented'));
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    return const Right(unit);
  }
}
