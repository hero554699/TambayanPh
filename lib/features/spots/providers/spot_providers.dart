import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/spot_repository.dart';
import '../domain/spot.dart';

final spotRepositoryProvider = Provider<SpotRepository>(
  (ref) => SpotRepository(FirebaseFirestore.instance, FirebaseAuth.instance),
);

final publicSpotsProvider = StreamProvider<List<Spot>>(
  (ref) => ref.watch(spotRepositoryProvider).watchPublicSpots(),
);

final archivedSpotsProvider = StreamProvider<List<Spot>>(
  (ref) => ref.watch(spotRepositoryProvider).watchArchivedSpots(),
);

final mySpotsProvider = StreamProvider<List<Spot>>(
  (ref) => ref.watch(spotRepositoryProvider).watchMySpots(),
);

final ownedHideoutsProvider = StreamProvider<List<Spot>>(
  (ref) => ref.watch(spotRepositoryProvider).watchOwnedHideouts(),
);

final joinedHideoutsProvider = StreamProvider<List<Spot>>(
  (ref) => ref.watch(spotRepositoryProvider).watchJoinedHideouts(),
);
