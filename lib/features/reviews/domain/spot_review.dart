import 'package:cloud_firestore/cloud_firestore.dart';

class SpotReview {
  const SpotReview({
    required this.id,
    required this.userId,
    required this.userName,
    required this.rating,
    required this.comment,
    this.photoUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String userId;
  final String userName;
  final int rating;
  final String comment;
  final String? photoUrl;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory SpotReview.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    DateTime? date(Object? value) => value is Timestamp ? value.toDate() : null;
    return SpotReview(
      id: doc.id,
      userId: data['userId'] as String? ?? '',
      userName: data['userName'] as String? ?? 'Tambayan member',
      rating: (data['rating'] as num?)?.toInt() ?? 0,
      comment: data['comment'] as String? ?? '',
      photoUrl: data['photoUrl'] as String?,
      createdAt: date(data['createdAt']),
      updatedAt: date(data['updatedAt']),
    );
  }
}
