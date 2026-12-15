import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../data/osm_place_search.dart';

const _defaultPinCenter = LatLng(14.6536, 121.0685);

@immutable
class SpotLocationSelection {
  const SpotLocationSelection({required this.point, required this.address});
  final LatLng point;
  final String address;
}

class SpotLocationPickerScreen extends StatefulWidget {
  const SpotLocationPickerScreen({
    super.key,
    this.initialPoint,
    this.initialQuery = '',
  });

  final LatLng? initialPoint;
  final String initialQuery;

  @override
  State<SpotLocationPickerScreen> createState() =>
      _SpotLocationPickerScreenState();
}

class _SpotLocationPickerScreenState extends State<SpotLocationPickerScreen> {
  final _controller = MapController();
  final _searchController = TextEditingController();
  final _searchService = OsmPlaceSearch();
  late LatLng _pin = widget.initialPoint ?? _defaultPinCenter;
  String _address = '';
  List<OsmPlaceResult> _results = const [];
  bool _loading = false;
  bool _mapReady = false;

  @override
  void initState() {
    super.initState();
    _searchController.text = widget.initialQuery;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchService.close();
    super.dispose();
  }

  Future<void> _search() async {
    final query = _searchController.text.trim();
    if (query.length < 3) {
      _message('Type at least 3 characters to search.');
      return;
    }
    setState(() => _loading = true);
    try {
      final results = await _searchService.search(query);
      if (!mounted) return;
      setState(() => _results = results);
      if (results.isEmpty)
        _message('No matching places found. Try a nearby landmark.');
    } catch (error) {
      if (mounted)
        _message('Place search failed. Check your internet and try again.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _choose(OsmPlaceResult result) {
    setState(() {
      _pin = result.point;
      _address = result.name;
      _results = const [];
    });
    _moveTo(result.point, 17);
  }

  void _moveTo(LatLng point, double zoom) {
    if (!_mapReady) return;
    try {
      _controller.move(point, zoom);
    } catch (_) {
      // The map can be temporarily detached during screen transitions.
    }
  }

  Future<void> _locateMe() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services first.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Allow location access to use your current position.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() {
        _pin = point;
        _address = 'Current device location';
      });
      _moveTo(point, 17);
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        _message(
          friendlyErrorMessage(
            error,
            fallback: 'Could not get your location. Please try again.',
          ),
        );
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(
      title: const Text('Pin your spot'),
      backgroundColor: AppColors.mapBackground,
    ),
    body: Stack(
      children: [
        FlutterMap(
          mapController: _controller,
          options: MapOptions(
            initialCenter: _pin,
            initialZoom: widget.initialPoint == null ? 13 : 17,
            onMapReady: () => _mapReady = true,
            onTap: (_, point) => setState(() {
              _pin = point;
              _address = 'Pinned location';
              _results = const [];
            }),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.herocamillus.tambayan_ph',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: _pin,
                  width: 54,
                  height: 64,
                  child: const Column(
                    children: [
                      Icon(
                        Icons.location_pin,
                        size: 46,
                        color: AppColors.mapPrimary,
                      ),
                      SizedBox(height: 0),
                    ],
                  ),
                ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution('© OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Column(
            children: [
              Material(
                elevation: 3,
                borderRadius: BorderRadius.circular(16),
                child: TextField(
                  controller: _searchController,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _search(),
                  decoration: InputDecoration(
                    hintText: 'Search a place or address',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: _loading ? null : _search,
                      icon: _loading
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.arrow_forward),
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .94),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Tap the map to place the pin at your spot.',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
              if (_results.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 6),
                  constraints: const BoxConstraints(maxHeight: 230),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: const [
                      BoxShadow(color: Colors.black26, blurRadius: 8),
                    ],
                  ),
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _results.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) => ListTile(
                      dense: true,
                      leading: const Icon(
                        Icons.place_outlined,
                        color: AppColors.mapPrimary,
                      ),
                      title: Text(
                        _results[index].name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => _choose(_results[index]),
                    ),
                  ),
                ),
            ],
          ),
        ),
        Positioned(
          right: 16,
          bottom: 104,
          child: FloatingActionButton.small(
            heroTag: 'picker-current-location',
            backgroundColor: Colors.white,
            foregroundColor: AppColors.mapPrimary,
            onPressed: _locateMe,
            child: const Icon(Icons.my_location),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 16,
          child: SafeArea(
            top: false,
            child: Card(
              elevation: 5,
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _address.isEmpty
                          ? 'Tap the map to place the pin'
                          : _address,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_pin.latitude.toStringAsFixed(5)}, ${_pin.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.mapSubtext,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).pop(
                          SpotLocationSelection(point: _pin, address: _address),
                        ),
                        icon: const Icon(Icons.check),
                        label: const Text('Use this location'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.mapPrimary,
                          minimumSize: const Size.fromHeight(48),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
