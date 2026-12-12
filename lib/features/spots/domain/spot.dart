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
    required this.status,
    required this.visibility,
    this.tags = const [],
    this.vibeStatus,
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
  final String status;
  final String visibility;
  final List<String> tags;
  final String? vibeStatus;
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
    status: status,
    visibility: visibility,
    tags: tags,
    vibeStatus: vibeStatus,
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
      status: data['status'] as String? ?? 'active',
      visibility: data['visibility'] as String? ?? 'public',
      tags: (data['tags'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      vibeStatus: data['vibeStatus'] as String?,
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
    'status': status,
    'visibility': visibility,
    'tags': tags,
    if (vibeStatus != null) 'vibeStatus': vibeStatus,
    'photoUrls': photoUrls,
    'lat': latitude,
    'lng': longitude,
    'inviteToken': inviteToken,
  };
}
