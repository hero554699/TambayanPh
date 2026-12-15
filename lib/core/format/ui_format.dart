import 'package:firebase_core/firebase_core.dart';

/// Short, friendly distance text for a distance in meters.
String formatDistance(double meters) {
  // freebuff fixed this
  if (!meters.isFinite || meters <= 0) return '0 m';
  if (meters < 1000) return '${meters.round()} m';
  final km = meters / 1000;
  if (km >= 100) return '${km.round()} km';
  return '${km.toStringAsFixed(1)} km';
}

/// Friendly walk time for a distance in meters. Returns an empty string when
/// the place is too far to reach on foot (100 km or more).
String formatWalkTime(double meters) {
  // freebuff fixed this
  if (!meters.isFinite || meters >= 100000) return '';
  final minutes = (meters / 80).ceil();
  if (minutes < 60) return '$minutes min walk';
  final hours = minutes ~/ 60;
  final rest = minutes % 60;
  return rest == 0 ? '$hours h walk' : '$hours h $rest min walk';
}

/// Distance plus walk time, e.g. "320 m away · 4 min walk".
String formatDistanceAndWalk(double meters) {
  // freebuff fixed this
  final distance = '${formatDistance(meters)} away';
  final walk = formatWalkTime(meters);
  return walk.isEmpty ? distance : '$distance · $walk';
}

/// Turns any error into one simple sentence for the user.
/// Never shows raw Firebase or exception text.
String friendlyErrorMessage(
  Object error, {
  String fallback = 'Something went wrong. Please try again.',
}) {
  // freebuff fixed this
  if (error is FirebaseException) {
    switch (error.code) {
      case 'permission-denied':
        return 'You do not have permission to do that right now.';
      case 'unauthenticated':
        return 'Please sign in again and try.';
      case 'unavailable':
      case 'network-request-failed':
      case 'deadline-exceeded':
        return 'Check your internet connection and try again.';
      case 'not-found':
        return 'This item no longer exists. Please refresh and try again.';
      case 'already-exists':
        return 'This item already exists.';
      case 'aborted':
        return 'Something changed. Please try again.';
      case 'resource-exhausted':
        return 'Too many tries. Please wait a moment and try again.';
      case 'invalid-argument':
        return 'Some details are not valid. Please check them and try again.';
      case 'requires-recent-login':
        return 'For your security, log out and sign in again, then try once more.';
      case 'wrong-password':
      case 'invalid-credential':
      case 'user-not-found':
        return 'The email or password is incorrect. Please try again.';
      case 'cancelled':
        return 'The action was cancelled.';
      default:
        return fallback;
    }
  }
  if (error is StateError) {
    final text = error.message.toString().replaceFirst('Bad state: ', '');
    return text.isEmpty ? fallback : text;
  }
  if (error is ArgumentError) {
    final text = error.message?.toString() ?? '';
    return text.isEmpty ? fallback : text;
  }
  return fallback;
}
