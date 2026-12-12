import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/review_repository.dart';
import '../domain/spot_review.dart';

final reviewRepositoryProvider = Provider<ReviewRepository>(
  (ref) => ReviewRepository(FirebaseFirestore.instance, FirebaseAuth.instance),
);

final spotReviewsProvider = StreamProvider.family<List<SpotReview>, String>(
  (ref, spotId) => ref.watch(reviewRepositoryProvider).watchReviews(spotId),
);

final mySpotReviewProvider = StreamProvider.family<SpotReview?, String>(
  (ref, spotId) => ref.watch(reviewRepositoryProvider).watchMyReview(spotId),
);
