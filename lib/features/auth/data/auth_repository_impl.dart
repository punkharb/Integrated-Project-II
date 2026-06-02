import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dartz/dartz.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/errors/error_messages.dart';
import '../domain/auth_repository.dart';
import '../domain/user_role.dart';

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  @override
  Stream<AppUser?> authStateChanges() {
    // switchMap pattern: cancel the previous Firestore listener whenever a
    // new Firebase Auth event arrives. asyncExpand would pause the outer
    // (Firebase Auth) stream while the inner Firestore stream is active;
    // since snapshots() never completes, that pause is permanent and
    // logout/re-login events are never received.
    final controller = StreamController<AppUser?>.broadcast();
    StreamSubscription<AppUser?>? firestoreSub;

    final authSub = _auth.authStateChanges().listen(
      (u) {
        firestoreSub?.cancel();
        firestoreSub = null;
        if (u == null) {
          controller.add(null);
          return;
        }
        final fallback = AppUser(
          uid: u.uid,
          email: u.email ?? '',
          role: UserRole.customer,
        );
        firestoreSub = _db
            .collection('users')
            .doc(u.uid)
            .snapshots()
            .map<AppUser?>((doc) {
              final data = doc.data();
              if (data == null) return fallback;
              return AppUser(
                uid: u.uid,
                email: u.email ?? data['email'] as String? ?? '',
                role: UserRole.fromId(data['role'] as String?),
                displayName: data['displayName'] as String? ?? '',
                avatarId: data['avatarId'] as String? ?? 'food',
                city: data['city'] as String? ?? '',
                bio: data['bio'] as String? ?? '',
                webAuthnCredentialIds: _webAuthnIds(data),
              );
            })
            .transform(
              StreamTransformer<AppUser?, AppUser?>.fromHandlers(
                handleError: (_, _, sink) => sink.add(fallback),
              ),
            )
            .listen(
              controller.add,
              onError: (e, s) => controller.addError(e, s),
            );
      },
      onError: (e, s) => controller.addError(e, s),
      onDone: controller.close,
    );

    controller.onCancel = () {
      authSub.cancel();
      firestoreSub?.cancel();
    };

    return controller.stream;
  }

  @override
  Future<Either<Failure, AppUser>> signInWithEmail(
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      final uid = cred.user!.uid;
      final doc = await _db.collection('users').doc(uid).get();
      final data = doc.data() ?? {};
      return Right(
        AppUser(
          uid: uid,
          email: email,
          role: UserRole.fromId(data['role'] as String?),
          displayName: data['displayName'] as String? ?? '',
          avatarId: data['avatarId'] as String? ?? 'food',
          city: data['city'] as String? ?? '',
          bio: data['bio'] as String? ?? '',
          webAuthnCredentialIds: _webAuthnIds(data),
        ),
      );
    } on FirebaseAuthException catch (e) {
      return Left(Failure(friendlyAuthError(e)));
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  List<String> _webAuthnIds(Map<String, dynamic> data) {
    final raw = data['webauthnCredentialIds'];
    if (raw is! List) return const [];
    return raw.whereType<String>().toList(growable: false);
  }

  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: req.email.trim(),
        password: req.password,
      );
      final uid = cred.user!.uid;
      await cred.user!.updateDisplayName(req.displayName);
      await _db.collection('users').doc(uid).set({
        'email': req.email.trim(),
        'displayName': req.displayName,
        'avatarId': req.avatarId,
        'city': req.city,
        'bio': req.bio,
        'role': req.role.id,
        if (req.role == UserRole.mechanic) 'specialities': req.specialities,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Right(
        AppUser(
          uid: uid,
          email: req.email,
          role: req.role,
          displayName: req.displayName,
          avatarId: req.avatarId,
          city: req.city,
          bio: req.bio,
        ),
      );
    } on FirebaseAuthException catch (e) {
      return Left(Failure(friendlyAuthError(e)));
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> signOut() async {
    try {
      await _auth.signOut();
      return const Right(unit);
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    try {
      final user = _auth.currentUser;
      final email = user?.email;
      if (user == null || email == null || email.isEmpty) {
        return const Left(Failure('Not signed in'));
      }
      // Re-auth always — Firebase requires a recent credential for
      // password updates, and the user just typed the current one, so it
      // costs us nothing to send it and keeps the flow predictable.
      final cred = EmailAuthProvider.credential(
        email: email,
        password: currentPassword,
      );
      await user.reauthenticateWithCredential(cred);
      await user.updatePassword(newPassword);
      return const Right(unit);
    } on FirebaseAuthException catch (e) {
      return Left(Failure(friendlyAuthError(e)));
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<void> addWebAuthnCredential(String uid, String credentialId) {
    return _db.collection('users').doc(uid).update({
      'webauthnCredentialIds': FieldValue.arrayUnion([credentialId]),
    });
  }

  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return Right(cred.user!.uid);
    } on FirebaseAuthException catch (e) {
      return Left(Failure(friendlyAuthError(e)));
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }

  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async {
    try {
      await _auth.currentUser?.updateDisplayName(req.displayName);
      await _db.collection('users').doc(uid).set({
        'email': req.email.trim(),
        'displayName': req.displayName,
        'avatarId': req.avatarId,
        'city': req.city,
        'bio': req.bio,
        'role': req.role.id,
        if (req.role == UserRole.mechanic) 'specialities': req.specialities,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return Right(
        AppUser(
          uid: uid,
          email: req.email,
          role: req.role,
          displayName: req.displayName,
          avatarId: req.avatarId,
          city: req.city,
          bio: req.bio,
        ),
      );
    } on FirebaseAuthException catch (e) {
      return Left(Failure(friendlyAuthError(e)));
    } catch (e) {
      return Left(Failure(friendlyError(e)));
    }
  }
}
