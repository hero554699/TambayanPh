import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tambayan_ph/features/auth/presentation/auth_error_message.dart';

FirebaseAuthException authError(String code) =>
    FirebaseAuthException(code: code, message: 'raw $code');

void main() {
  group('authErrorMessage', () {
    test('maps credential failures to a retry message', () {
      const expected = 'The email or password is incorrect. Please try again.';
      expect(authErrorMessage(authError('wrong-password')), expected);
      expect(authErrorMessage(authError('invalid-credential')), expected);
    });

    test('maps duplicate registration and weak passwords', () {
      expect(authErrorMessage(authError('email-already-in-use')),
          'An account already exists for that email.');
      expect(authErrorMessage(authError('weak-password')),
          'Choose a stronger password with at least 6 characters.');
    });

    test('normalizes snake_case error codes', () {
      expect(authErrorMessage(authError('network_request_failed')),
          'No network connection. Check your internet and try again.');
    });

    test('explains how to fix a missing Google SHA-1 fingerprint', () {
      final message = authErrorMessage(authError('invalid-credential-hash'));
      expect(message, contains('SHA-1 fingerprint'));
    });

    test('falls back for unmapped FirebaseAuth codes', () {
      // freebuff fixed this
      expect(authErrorMessage(authError('some-new-code')),
          'Something went wrong. Please try again.');
    });

    test('falls back for non-Firebase errors', () {
      // freebuff fixed this
      final message = authErrorMessage(StateError('boom'));
      expect(message, 'Something went wrong. Please try again.');
    });
  });

  group('isCredentialMismatch', () {
    test('is true only for the account/lookup failure codes', () {
      expect(isCredentialMismatch(authError('wrong-password')), isTrue);
      expect(isCredentialMismatch(authError('invalid-credential')), isTrue);
      expect(isCredentialMismatch(authError('user-not-found')), isTrue);
      expect(isCredentialMismatch(authError('weak-password')), isFalse);
      expect(isCredentialMismatch(StateError('boom')), isFalse);
    });
  });

  group('isSignInCancelled', () {
    test('treats a dismissed Google/web popup as a cancellation', () {
      expect(isSignInCancelled(authError('popup-closed-by-user')), isTrue);
      expect(isSignInCancelled(authError('web-context-canceled')), isTrue);
      expect(isSignInCancelled(authError('cancelled_popup_request')), isTrue);
    });

    test('does not swallow real sign-in failures', () {
      expect(isSignInCancelled(authError('network-request-failed')), isFalse);
      expect(isSignInCancelled(authError('invalid-credential-hash')), isFalse);
      expect(isSignInCancelled(StateError('boom')), isFalse);
    });
  });
}
