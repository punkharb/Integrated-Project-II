import 'package:firebase_auth/firebase_auth.dart';

/// Maps a [FirebaseAuthException] to a short, user-readable sentence.
///
/// Firebase's default messages leak the API contract ("The supplied auth
/// credential is incorrect, malformed or has expired.") which confuses
/// users and gives no actionable next step. This mapper picks based on
/// [FirebaseAuthException.code] so a wording change in Firebase doesn't
/// break the UX.
String friendlyAuthError(FirebaseAuthException e) {
  switch (e.code) {
    case 'invalid-credential':
    case 'invalid-login-credentials':
    case 'wrong-password':
    case 'user-not-found':
      return 'Email or password is wrong.';
    case 'invalid-email':
      return 'That email address looks invalid.';
    case 'user-disabled':
      return 'This account has been disabled. Contact support.';
    case 'email-already-in-use':
      return 'An account with this email already exists.';
    case 'weak-password':
      return 'Password is too weak. Use at least 6 characters.';
    case 'operation-not-allowed':
      return 'Email sign-in is currently disabled.';
    case 'too-many-requests':
      return 'Too many attempts. Wait a moment and try again.';
    case 'network-request-failed':
      return 'No internet connection. Check your network.';
    case 'requires-recent-login':
      return 'For security, please sign in again before doing this.';
    case 'credential-already-in-use':
      return 'This credential is linked to a different account.';
    case 'account-exists-with-different-credential':
      return 'You already signed up with a different method for this email.';
    case 'expired-action-code':
    case 'invalid-action-code':
      return 'That link expired. Request a new one.';
  }
  return 'Sign-in failed. Try again in a moment.';
}

/// Maps any thrown object to a user-readable sentence. Use for Firestore /
/// Storage / generic catches in repository impls.
String friendlyError(Object e) {
  if (e is FirebaseAuthException) return friendlyAuthError(e);
  if (e is FirebaseException) {
    switch (e.code) {
      case 'permission-denied':
        return "You don't have permission to do that.";
      case 'unavailable':
      case 'deadline-exceeded':
        return 'The server is busy. Try again in a moment.';
      case 'not-found':
        return "That item no longer exists.";
      case 'already-exists':
        return 'That item already exists.';
      case 'cancelled':
        return 'Action cancelled.';
      case 'unauthenticated':
        return 'You need to sign in first.';
      case 'resource-exhausted':
        return 'Too many requests. Slow down a bit.';
      case 'failed-precondition':
        return "That action isn't possible right now.";
    }
    return 'Something went wrong with the server. Try again.';
  }
  // Last resort — generic, never leak stack traces.
  return 'Something went wrong. Try again.';
}
