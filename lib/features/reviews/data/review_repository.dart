import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/spot_review.dart';

class ReviewRepository {
  ReviewRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> _reviews(String spotId) =>
      _firestore.collection('spots').doc(spotId).collection('reviews');

  Stream<List<SpotReview>> watchReviews(String spotId) =>
      _reviews(spotId)
          .orderBy('createdAt', descending: true)
          .snapshots()
          .map((snapshot) => snapshot.docs.map(SpotReview.fromDoc).toList());

  Stream<SpotReview?> watchMyReview(String spotId) {
    final user = _auth.currentUser;
    if (user == null) return Stream.value(null);
    return _reviews(spotId)
        .doc(user.uid)
        .snapshots()
        .map((doc) => doc.exists ? SpotReview.fromDoc(doc) : null);
  }

  Future<void> save({
    required String spotId,
    required int rating,
    required String comment,
    required String userName,
    String? photoUrl,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to write a review.');
    if (rating < 1 || rating > 5) throw ArgumentError('Choose 1 to 5 stars.');
    if (comment.trim().length > 300) {
      throw ArgumentError('Keep your comment under 300 characters.');
    }
    final ref = _reviews(spotId).doc(user.uid);
    await _firestore.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      transaction.set(ref, {
        'userId': user.uid,
        'userName': userName.trim().isEmpty
            ? 'Tambayan member'
            : userName.trim(),
        'rating': rating,
        'comment': comment.trim(),
        'photoUrl': photoUrl,
        if (!existing.exists) 'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  Future<void> delete(String spotId) async {
    final user = _auth.currentUser;
    if (user == null) throw StateError('Sign in to delete your review.');
    await _reviews(spotId).doc(user.uid).delete();
  }
}
