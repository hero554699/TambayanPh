import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

class OsmPlaceResult {
  const OsmPlaceResult({required this.name, required this.point});

  final String name;
  final LatLng point;
}

class OsmPlaceSearch {
  OsmPlaceSearch({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  static DateTime? _lastRequestAt;

  Future<List<OsmPlaceResult>> search(String query) async {
    final now = DateTime.now();
    final lastRequest = _lastRequestAt;
    if (lastRequest != null) {
      final wait = const Duration(seconds: 1) - now.difference(lastRequest);
      if (wait > Duration.zero) await Future<void>.delayed(wait);
    }
    _lastRequestAt = DateTime.now();
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'q': query,
      'format': 'jsonv2',
      'limit': '5',
      'addressdetails': '1',
      'accept-language': 'en',
      'countrycodes': 'ph',
    });
    final response = await _client
        .get(
          uri,
          headers: const {
            'User-Agent': 'TambayanPH/1.0 (community spot finder)',
            'Accept': 'application/json',
          },
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200) {
      throw Exception('Place search failed (${response.statusCode}).');
    }
    final payload = jsonDecode(response.body);
    if (payload is! List) return const [];
    return payload
        .whereType<Map<String, dynamic>>()
        .map((item) {
          final latitude = double.tryParse(item['lat']?.toString() ?? '');
          final longitude = double.tryParse(item['lon']?.toString() ?? '');
          final name = item['display_name']?.toString().trim() ?? '';
          if (latitude == null || longitude == null || name.isEmpty)
            return null;
          return OsmPlaceResult(name: name, point: LatLng(latitude, longitude));
        })
        .whereType<OsmPlaceResult>()
        .toList();
  }

  void close() => _client.close();
}
