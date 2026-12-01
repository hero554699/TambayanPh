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
    this.latitude,
    this.longitude,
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
  final double? latitude;
  final double? longitude;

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
      latitude: (data['lat'] as num?)?.toDouble(),
      longitude: (data['lng'] as num?)?.toDouble(),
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
    'lat': latitude,
    'lng': longitude,
  };
}
