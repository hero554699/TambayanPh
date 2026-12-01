import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../domain/spot.dart';

class SpotRepository {
  SpotRepository(this._firestore, this._auth);

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;
  CollectionReference<Map<String, dynamic>> get _spots =>
      _firestore.collection('spots');

  Stream<List<Spot>> watchPublicSpots() => _spots
      .where('visibility', isEqualTo: 'public')
      .where('status', isEqualTo: 'active')
      .snapshots()
      .map((snapshot) => snapshot.docs.map(Spot.fromDoc).toList());

  Stream<List<Spot>> watchArchivedSpots() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _spots
        .where('ownerId', isEqualTo: uid)
        .where('status', isEqualTo: 'archived')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Spot.fromDoc).toList());
  }

  Future<void> save(Spot spot, {String? id}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to save a spot.');
    final data = spot.toMap()
      ..['ownerId'] = uid
      ..['updatedAt'] = FieldValue.serverTimestamp();
    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      await _spots.add(data);
    } else {
      await _spots.doc(id).update(data);
    }
  }

  Future<void> setStatus(String id, String status) async {
    await _spots.doc(id).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String id) => _spots.doc(id).delete();
}
