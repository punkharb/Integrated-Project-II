// Unit/widget test for the Web confirmation gate (`showWebConfirmGate`).
//
// Runs on the Dart VM — no browser, no Firebase init. We drive the gate by
// overriding three providers:
//   - authStateProvider     → a signed-in AppUser (or null for the negative)
//   - webAuthnServiceProvider → a fake WebAuthnService whose outcome we control
//   - authRepositoryProvider  → a fake capturing addWebAuthnCredential calls
//
// The gate's documented contract (see web_confirm_gate.dart):
//   * not signed in / empty email           → returns false immediately
//   * service.isSupported && outcome.passed  → returns true; persists a fresh
//                                              credentialId iff newCredentialId
//                                              != null
//   * service.isSupported == false OR ceremony not passed → falls through to
//     the password modal (`showWebPasswordConfirm`)
//
// For the fallback path we cannot easily drive the real password re-auth (it
// calls FirebaseAuth.instance which is uninitialised on the VM), so we assert
// the gate *reached* the fallback by verifying the password dialog renders —
// proving WebAuthn was NOT the decider — then cancel it and confirm `false`.

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:repairapp/core/services/webauthn_service.dart';
import 'package:repairapp/features/auth/domain/auth_repository.dart';
import 'package:repairapp/features/auth/domain/user_role.dart';
import 'package:repairapp/features/auth/presentation/auth_providers.dart';
import 'package:repairapp/features/auth/presentation/web_confirm_gate.dart';

/// Fake [WebAuthnService] whose `isSupported` flag and `confirm` outcome are
/// fully test-controlled. Records the args of the last `confirm` call.
class _FakeWebAuthnService implements WebAuthnService {
  _FakeWebAuthnService({required this.supported, required this.outcome});

  final bool supported;
  final WebAuthnOutcome outcome;

  int confirmCalls = 0;
  String? lastUid;
  String? lastEmail;
  List<String>? lastRegisteredIds;
  String? lastReason;

  @override
  bool get isSupported => supported;

  @override
  Future<WebAuthnOutcome> confirm({
    required String uid,
    required String email,
    required String displayName,
    required List<String> registeredCredentialIds,
    required String reason,
  }) async {
    confirmCalls++;
    lastUid = uid;
    lastEmail = email;
    lastRegisteredIds = registeredCredentialIds;
    lastReason = reason;
    return outcome;
  }
}

/// Fake [AuthRepository] that captures `addWebAuthnCredential` invocations.
/// Mirrors the established `_FakeAuthRepo` pattern from the other auth tests.
class _FakeAuthRepo implements AuthRepository {
  int addCredCalls = 0;
  final List<({String uid, String credentialId})> addCredArgs = [];

  @override
  Future<void> addWebAuthnCredential(String uid, String credentialId) async {
    addCredCalls++;
    addCredArgs.add((uid: uid, credentialId: credentialId));
  }

  @override
  Stream<AppUser?> authStateChanges() => Stream.value(null);

  @override
  Future<Either<Failure, AppUser>> signInWithEmail(String e, String p) async =>
      const Left(Failure('unused'));

  @override
  Future<Either<Failure, AppUser>> signUpWithProfile(SignupRequest req) async =>
      const Left(Failure('unused'));

  @override
  Future<Either<Failure, Unit>> signOut() async => const Right(unit);

  @override
  Future<Either<Failure, Unit>> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, String>> createAuthUser(
    String email,
    String password,
  ) async => const Left(Failure('unused'));

  @override
  Future<Either<Failure, AppUser>> writeUserProfile(
    String uid,
    SignupRequest req,
  ) async => const Left(Failure('unused'));
}

const _signedInUser = AppUser(
  uid: 'user-123',
  email: 'signed.in@refix.test',
  role: UserRole.customer,
  displayName: 'Mira',
  webAuthnCredentialIds: ['existing-cred'],
);

/// Holds the latest gate result for assertions after the gate completes.
class _GateProbe {
  bool? result;
  bool completed = false;
}

/// Pumps a host widget whose single button invokes [showWebConfirmGate],
/// then taps it to fire the gate. Returns a [_GateProbe] whose `result` is
/// populated once the gate's future completes (which is immediate for the
/// pass / not-signed-in paths and only after the password modal closes for the
/// fallback path).
Future<_GateProbe> _pumpAndFireGate(
  WidgetTester tester, {
  required AppUser? user,
  required WebAuthnService webAuthn,
  required AuthRepository authRepo,
  String reason = 'confirm this action',
}) async {
  final probe = _GateProbe();

  final host = Consumer(
    builder: (context, ref, _) {
      // Watch the auth stream so the provider is subscribed and resolved to
      // AsyncData *before* the gate reads it via `ref.read` on tap. Without an
      // active listener the StreamProvider would still be in AsyncLoading at
      // read time and the gate would wrongly short-circuit as "not signed in".
      ref.watch(authStateProvider);
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (innerContext) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  probe.result = await showWebConfirmGate(
                    innerContext,
                    ref,
                    reason: reason,
                  );
                  probe.completed = true;
                },
                child: const Text('go'),
              ),
            ),
          ),
        ),
      );
    },
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        webAuthnServiceProvider.overrideWithValue(webAuthn),
        authRepositoryProvider.overrideWithValue(authRepo),
        authStateProvider.overrideWith((_) => Stream<AppUser?>.value(user)),
      ],
      child: host,
    ),
  );
  // Let the authStateProvider stream resolve from AsyncLoading to AsyncData
  // (a microtask) before tapping — otherwise `asData?.value` is still null and
  // the gate would short-circuit as "not signed in".
  await tester.pump();
  await tester.pump(Duration.zero);
  await tester.tap(find.text('go'));
  // First pump flushes the synchronous part of the gate up to the first await;
  // the second lets the fake `confirm()` future + any modal mount resolve.
  await tester.pump();
  await tester.pump();
  return probe;
}

void main() {
  testWidgets(
    'not signed in (authState null) → returns false, WebAuthn never consulted',
    (tester) async {
      final webAuthn = _FakeWebAuthnService(
        supported: true,
        outcome: const WebAuthnOutcome(passed: true, newCredentialId: 'x'),
      );
      final authRepo = _FakeAuthRepo();

      final probe = await _pumpAndFireGate(
        tester,
        user: null,
        webAuthn: webAuthn,
        authRepo: authRepo,
      );
      await tester.pump();

      expect(probe.completed, isTrue);
      expect(probe.result, isFalse);
      expect(
        webAuthn.confirmCalls,
        0,
        reason: 'no user → must short-circuit before the ceremony',
      );
      expect(authRepo.addCredCalls, 0);
    },
  );

  testWidgets(
    'ceremony passes with a fresh credential → returns true AND persists id',
    (tester) async {
      final webAuthn = _FakeWebAuthnService(
        supported: true,
        outcome: const WebAuthnOutcome(passed: true, newCredentialId: 'abc'),
      );
      final authRepo = _FakeAuthRepo();

      final probe = await _pumpAndFireGate(
        tester,
        user: _signedInUser,
        webAuthn: webAuthn,
        authRepo: authRepo,
        reason: 'publish your post',
      );
      await tester.pump();

      expect(probe.completed, isTrue);
      expect(probe.result, isTrue);
      expect(webAuthn.confirmCalls, 1);
      // Ceremony got the right context to authenticate against.
      expect(webAuthn.lastUid, _signedInUser.uid);
      expect(webAuthn.lastEmail, _signedInUser.email);
      expect(webAuthn.lastRegisteredIds, _signedInUser.webAuthnCredentialIds);
      expect(webAuthn.lastReason, 'publish your post');
      // Fresh credential id was persisted exactly once with the right args.
      expect(authRepo.addCredCalls, 1);
      expect(authRepo.addCredArgs.single.uid, _signedInUser.uid);
      expect(authRepo.addCredArgs.single.credentialId, 'abc');
    },
  );

  testWidgets(
    'ceremony passes against an existing passkey (newCredentialId null) → '
    'returns true, no addWebAuthnCredential call',
    (tester) async {
      final webAuthn = _FakeWebAuthnService(
        supported: true,
        outcome: const WebAuthnOutcome(passed: true, newCredentialId: null),
      );
      final authRepo = _FakeAuthRepo();

      final probe = await _pumpAndFireGate(
        tester,
        user: _signedInUser,
        webAuthn: webAuthn,
        authRepo: authRepo,
      );
      await tester.pump();

      expect(probe.completed, isTrue);
      expect(probe.result, isTrue);
      expect(webAuthn.confirmCalls, 1);
      expect(
        authRepo.addCredCalls,
        0,
        reason: 'authenticating an existing passkey must not re-register it',
      );
    },
  );

  testWidgets(
    'WebAuthn unsupported → ceremony skipped, falls back to password modal',
    (tester) async {
      // isSupported == false: the gate must NOT call confirm and must drop
      // straight to the password fallback. We prove the fallback was reached
      // by asserting the password dialog renders.
      final webAuthn = _FakeWebAuthnService(
        supported: false,
        // Outcome is irrelevant — confirm() should never be called.
        outcome: const WebAuthnOutcome(passed: true, newCredentialId: 'nope'),
      );
      final authRepo = _FakeAuthRepo();

      final probe = await _pumpAndFireGate(
        tester,
        user: _signedInUser,
        webAuthn: webAuthn,
        authRepo: authRepo,
      );
      // The password modal blocks the gate future — it has not completed.
      await tester.pump();

      // WebAuthn was NOT the decider.
      expect(
        webAuthn.confirmCalls,
        0,
        reason: 'unsupported service must skip the ceremony entirely',
      );
      expect(
        probe.completed,
        isFalse,
        reason: 'gate is parked on the password modal, awaiting input',
      );
      // The password fallback modal is showing.
      expect(find.text('Confirm your password'), findsOneWidget);
      expect(
        find.text(
          'Biometric is unavailable on web. Re-enter your password to '
          'confirm this action.',
        ),
        findsOneWidget,
      );
      expect(authRepo.addCredCalls, 0);
    },
  );

  testWidgets(
    'supported ceremony fails (cancel) → falls back to password modal',
    (tester) async {
      // passed:false, unsupported:false models a real cancel/failure. The gate
      // should still drop to the password fallback rather than hard-block.
      final webAuthn = _FakeWebAuthnService(
        supported: true,
        outcome: const WebAuthnOutcome(passed: false),
      );
      final authRepo = _FakeAuthRepo();

      final probe = await _pumpAndFireGate(
        tester,
        user: _signedInUser,
        webAuthn: webAuthn,
        authRepo: authRepo,
      );
      // confirm() is async; let it resolve and the fallback modal mount.
      await tester.pump();

      expect(
        webAuthn.confirmCalls,
        1,
        reason: 'supported service is consulted once',
      );
      // Cancelled ceremony → password fallback modal is showing.
      expect(find.text('Confirm your password'), findsOneWidget);
      expect(
        probe.completed,
        isFalse,
        reason: 'gate parked on the password modal after a failed ceremony',
      );
      expect(authRepo.addCredCalls, 0);
    },
  );
}
