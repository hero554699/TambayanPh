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

  Stream<List<Spot>> watchMySpots() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _spots
        .where('ownerId', isEqualTo: uid)
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Spot.fromDoc).toList());
  }

  Stream<List<Spot>> watchOwnedHideouts() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _spots
        .where('ownerId', isEqualTo: uid)
        .where('visibility', isEqualTo: 'secret')
        .where('status', isEqualTo: 'active')
        .snapshots()
        .map((snapshot) => snapshot.docs.map(Spot.fromDoc).toList());
  }

  Stream<List<Spot>> watchJoinedHideouts() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return Stream.value(const []);
    return _firestore
        .collection('users')
        .doc(uid)
        .collection('hideouts')
        .snapshots()
        .asyncMap((snapshot) async {
          final result = <Spot>[];
          for (final membership in snapshot.docs) {
            try {
              final doc = await _spots.doc(membership.id).get();
              if (doc.exists &&
                  doc.data()?['visibility'] == 'secret' &&
                  doc.data()?['status'] == 'active') {
                result.add(Spot.fromDoc(doc));
              }
            } on FirebaseException catch (error) {
              if (error.code != 'permission-denied' &&
                  error.code != 'not-found') {
                rethrow;
              }
            }
          }
          return result;
        });
  }

  Future<String> save(Spot spot, {String? id}) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to save a spot.');
    final user = _auth.currentUser!;
    final ownerName = await _ownerName(user);
    final data = spot.toMap()
      ..['ownerId'] = uid
      ..['ownerName'] = ownerName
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

  /// Repairs legacy spots that were created before owner names were stored.
  /// Only the signed-in user's own spots are touched; ownerId is never changed.
  Future<void> backfillMyOwnerNames() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final name = await _ownerName(user);
    final snapshot = await _spots.where('ownerId', isEqualTo: user.uid).get();
    final legacySpots = snapshot.docs.where((doc) {
      final existing = (doc.data()['ownerName'] as String?)?.trim();
      return existing == null ||
          existing.isEmpty ||
          existing.toLowerCase() == 'spot owner';
    }).toList();
    for (var start = 0; start < legacySpots.length; start += 400) {
      final batch = _firestore.batch();
      for (final spot in legacySpots.skip(start).take(400)) {
        batch.update(spot.reference, {'ownerName': name});
      }
      await batch.commit();
    }
  }

  Future<String> _ownerName(User user) async {
    String? name;
    try {
      final profile = await _firestore.collection('users').doc(user.uid).get();
      name = (profile.data()?['displayName'] as String?)?.trim();
    } on FirebaseException {
      // Auth still provides a usable name if the optional profile read fails.
    }
    name = name?.isNotEmpty == true
        ? name
        : user.displayName?.trim().isNotEmpty == true
        ? user.displayName!.trim()
        : user.email?.split('@').first.trim();
    final value = name?.isNotEmpty == true ? name! : 'Tambayan member';
    return value.length > 60 ? value.substring(0, 60) : value;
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
    await _firestore
        .collection('users')
        .doc(uid)
        .collection('hideouts')
        .doc(spotId)
        .set({
          'spotId': spotId,
          'joinedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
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
