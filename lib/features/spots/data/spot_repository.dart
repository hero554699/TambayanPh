import 'dart:convert';
import 'dart:math';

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

  Future<String> save(Spot spot, {String? id}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to save a spot.');
    final data = spot.toMap()
      ..['ownerId'] = uid
      ..['updatedAt'] = FieldValue.serverTimestamp();
    String spotId;
    if (id == null) {
      data['createdAt'] = FieldValue.serverTimestamp();
      final doc = await _spots.add(data);
      spotId = doc.id;
    } else {
      await _spots.doc(id).update(data);
      spotId = id;
    }
    if (spot.visibility == 'secret' && spot.inviteToken != null) {
      await _spots.doc(spotId).collection('invites').doc(spot.inviteToken).set({
        'spotId': spotId,
        'token': spot.inviteToken,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } else if (spot.visibility != 'secret') {
      for (final collectionName in ['invites', 'members']) {
        final existing = await _spots
            .doc(spotId)
            .collection(collectionName)
            .get();
        for (var start = 0; start < existing.docs.length; start += 400) {
          final batch = _firestore.batch();
          for (final document in existing.docs.skip(start).take(400)) {
            batch.delete(document.reference);
          }
          await batch.commit();
        }
      }
    }
    return spotId;
  }

  Future<Spot> acceptInvite({
    required String spotId,
    required String token,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to join a hideout.');
    final spot = _spots.doc(spotId);
    final invite = await spot.collection('invites').doc(token).get();
    if (!invite.exists || invite.data()?['spotId'] != spotId) {
      throw StateError('This hideout invitation is invalid or expired.');
    }
    final member = spot.collection('members').doc(uid);
    if (!(await member.get()).exists) {
      await member.set({
        'userId': uid,
        'inviteToken': token,
        'joinedAt': FieldValue.serverTimestamp(),
      });
    }
    final snapshot = await spot.get();
    if (!snapshot.exists)
      throw StateError('This hideout is no longer available.');
    return Spot.fromDoc(snapshot);
  }

  Future<String> regenerateInvite(String spotId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to manage this hideout.');
    final token = base64Url
        .encode(List<int>.generate(32, (_) => Random.secure().nextInt(256)))
        .replaceAll('=', '');
    final spot = _spots.doc(spotId);
    final existing = await spot.collection('invites').get();
    final batch = _firestore.batch();
    for (final invite in existing.docs) {
      batch.delete(invite.reference);
    }
    batch.update(spot, {
      'inviteToken': token,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(spot.collection('invites').doc(token), {
      'spotId': spotId,
      'token': token,
      'createdBy': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
    return token;
  }

  Future<void> setStatus(String id, String status) async {
    await _spots.doc(id).update({
      'status': status,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> delete(String id) async {
    final spot = _spots.doc(id);
    for (final collectionName in ['reviews', 'invites', 'members']) {
      final collection = spot.collection(collectionName);
      while (true) {
        final page = await collection.limit(400).get();
        if (page.docs.isEmpty) break;
        final batch = _firestore.batch();
        for (final document in page.docs) {
          batch.delete(document.reference);
        }
        await batch.commit();
      }
    }
    await spot.delete();
  }
}
