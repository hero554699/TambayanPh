import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SpotReportRepository {
  SpotReportRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  Future<void> submit({
    required String spotId,
    required String reason,
    required String details,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to report a spot.');
    const reasons = {
      'Fake or spam',
      'Inappropriate',
      'Wrong location',
      'Something else',
    };
    if (!reasons.contains(reason)) throw ArgumentError('Choose a reason.');
    if (details.trim().length > 300) {
      throw ArgumentError('Keep details under 300 characters.');
    }

    await _firestore.collection('reports').add({
      'targetType': 'spot',
      'targetId': spotId,
      'reporterId': user.uid,
      'reason': reason,
      'details': details.trim(),
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
