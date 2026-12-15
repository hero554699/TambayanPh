import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class VibeRepository {
  VibeRepository(this._db, this._auth);
  final FirebaseFirestore _db;
  final FirebaseAuth _auth;

  Future<void> submit(String spotId, String vibe) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to check the vibe.');
    if (!const {'chill', 'moderate', 'packed'}.contains(vibe)) {
      throw ArgumentError('Choose a valid vibe.');
    }
    final spot = _db.collection('spots').doc(spotId);
    final check = spot.collection('vibeChecks').doc(uid);
    await _db.runTransaction((transaction) async {
      final snapshot = await transaction.get(check);
      final last = snapshot.data()?['createdAt'];
      if (last is Timestamp &&
          DateTime.now().difference(last.toDate()) <
              const Duration(minutes: 15)) {
        final remaining =
            15 - DateTime.now().difference(last.toDate()).inMinutes;
        throw StateError(
          'You can update your vibe again in about $remaining min.',
        );
      }
      transaction.set(check, {
        'userId': uid,
        'status': vibe,
        'createdAt': FieldValue.serverTimestamp(),
      });
      transaction.update(spot, {
        'vibeStatus': vibe,
        'vibeUpdatedAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
