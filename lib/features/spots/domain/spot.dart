import 'package:cloud_firestore/cloud_firestore.dart';

class Spot {
  const Spot({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.address,
    required this.hours,
    required this.priceRange,
    required this.ownerId,
    this.ownerName,
    required this.status,
    required this.visibility,
    this.tags = const [],
    this.vibeStatus,
    this.vibeUpdatedAt,
    this.photoUrls = const [],
    this.latitude,
    this.longitude,
    this.inviteToken,
  });

  final String id;
  final String name;
  final String category;
  final String description;
  final String address;
  final String hours;
  final String priceRange;
  final String ownerId;
  final String? ownerName;
  final String status;
  final String visibility;
  final List<String> tags;
  final String? vibeStatus;
  final DateTime? vibeUpdatedAt;
  String? get activeVibeStatus {
    final updated = vibeUpdatedAt;
    if (vibeStatus == null ||
        updated == null ||
        DateTime.now().difference(updated) > const Duration(minutes: 45)) {
      return null;
    }
    return vibeStatus;
  }

  final List<String> photoUrls;
  final double? latitude;
  final double? longitude;
  final String? inviteToken;

  Spot copyWith({String? id, String? inviteToken}) => Spot(
    id: id ?? this.id,
    name: name,
    category: category,
    description: description,
    address: address,
    hours: hours,
    priceRange: priceRange,
    ownerId: ownerId,
    ownerName: ownerName,
    status: status,
    visibility: visibility,
    tags: tags,
    vibeStatus: vibeStatus,
    vibeUpdatedAt: vibeUpdatedAt,
    photoUrls: photoUrls,
    latitude: latitude,
    longitude: longitude,
    inviteToken: inviteToken ?? this.inviteToken,
  );

  factory Spot.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? const <String, dynamic>{};
    return Spot(
      id: doc.id,
      name: data['name'] as String? ?? 'Unnamed spot',
      category: data['category'] as String? ?? 'Other',
      description: data['description'] as String? ?? '',
      address: data['address'] as String? ?? '',
      hours: data['hours'] as String? ?? 'Hours not set',
      priceRange: data['priceRange'] as String? ?? 'Unspecified',
      ownerId: data['ownerId'] as String? ?? '',
      ownerName: data['ownerName'] as String?,
      status: data['status'] as String? ?? 'active',
      visibility: data['visibility'] as String? ?? 'public',
      tags: (data['tags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      vibeStatus: data['vibeStatus'] as String?,
      vibeUpdatedAt: data['vibeUpdatedAt'] is Timestamp
          ? (data['vibeUpdatedAt'] as Timestamp).toDate()
          : null,
      photoUrls: (data['photoUrls'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      latitude: (data['lat'] as num?)?.toDouble(),
      longitude: (data['lng'] as num?)?.toDouble(),
      inviteToken: data['inviteToken'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'category': category,
    'description': description,
    'address': address,
    'hours': hours,
    'priceRange': priceRange,
    'ownerId': ownerId,
    if (ownerName != null) 'ownerName': ownerName,
    'status': status,
    'visibility': visibility,
    'tags': tags,
    if (vibeStatus != null) 'vibeStatus': vibeStatus,
    if (vibeUpdatedAt != null)
      'vibeUpdatedAt': Timestamp.fromDate(vibeUpdatedAt!),
    'photoUrls': photoUrls,
    'lat': latitude,
    'lng': longitude,
    'inviteToken': inviteToken,
  };
}
