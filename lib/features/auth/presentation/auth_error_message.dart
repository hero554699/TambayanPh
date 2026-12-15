import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/format/ui_format.dart';

bool isCredentialMismatch(Object error) {
  if (error is! FirebaseAuthException) return false;
  final code = error.code.toLowerCase().replaceAll('_', '-');
  return code == 'wrong-password' || code == 'invalid-credential' || code == 'user-not-found';
}

bool isSignInCancelled(Object error) {
  if (error is GoogleSignInException) {
    return error.code == GoogleSignInExceptionCode.canceled;
  }
  if (error is! FirebaseAuthException) return false;
  final code = error.code.toLowerCase().replaceAll('_', '-');
  return const {
    'web-context-canceled',
    'popup-closed-by-user',
    'cancelled-popup-request',
    'canceled',
    'cancelled',
  }.contains(code);
}

String authErrorMessage(Object error) {
  if (error is GoogleSignInException) {
    return 'Could not sign in with Google. Check your connection and try again.';
  }
  if (error is FirebaseAuthException) {
    final code = error.code.toLowerCase().replaceAll('_', '-');
    switch (code) {
      case 'wrong-password':
      case 'invalid-credential':
        return 'The email or password is incorrect. Please try again.';
      case 'user-not-found':
        return 'No account was found for that email.';
      case 'email-already-in-use':
        return 'An account already exists for that email.';
      case 'weak-password':
        return 'Choose a stronger password with at least 6 characters.';
      case 'network-request-failed':
        return 'No network connection. Check your internet and try again.';
      case 'configuration-not-found':
        return 'Email and password sign-in is not enabled for this Firebase project. Enable it in Firebase Console under Authentication → Sign-in method.';
      case 'operation-not-allowed':
        return 'Email and password sign-in is disabled for this Firebase project. Enable it in Firebase Console under Authentication → Sign-in method.';
      case 'invalid-email':
        return 'Enter a valid email address.';
      case 'invalid-credential-hash':
        return 'Google sign-in is not configured for this Android build yet. Add its SHA-1 fingerprint in Firebase and replace google-services.json.';
      case 'google-sign-in-failed':
        return 'Google sign-in did not return a valid account. Please try again.';
    }
  }
  if (error is FirebaseException) {
    // freebuff fixed this
    return friendlyErrorMessage(error);
  }
  // freebuff fixed this
  return 'Something went wrong. Please try again.';
}
