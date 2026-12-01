import 'package:flutter_map/flutter_map.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/theme/app_colors.dart';
import '../../spots/domain/spot.dart';
import '../../spots/presentation/spot_detail_screen.dart';
import '../../spots/presentation/spot_form_screen.dart';
import '../../spots/presentation/spots_list_screen.dart';
import '../../spots/providers/spot_providers.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  static const _defaultCenter = LatLng(14.6537, 121.0685);
  final _mapController = MapController();
  LatLng? _userLocation;
  Spot? _selected;
  bool _locating = false;
  String? _locationMessage;

  Future<void> _locate() async {
    setState(() {
      _locating = true;
      _locationMessage = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services to find nearby spots.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError(
          'Location permission is needed to show your location.',
        );
      }
      final position = await Geolocator.getCurrentPosition();
      final point = LatLng(position.latitude, position.longitude);
      if (!mounted) return;
      setState(() => _userLocation = point);
      _mapController.move(point, 15);
    } on FirebaseException catch (error) {
      if (mounted)
        setState(() => _locationMessage = error.message ?? error.code);
    } catch (error) {
      if (mounted)
        setState(
          () => _locationMessage = error.toString().replaceFirst(
            'Bad state: ',
            '',
          ),
        );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spots = ref.watch(publicSpotsProvider);
    final spotItems = spots.asData?.value ?? const <Spot>[];
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _defaultCenter,
                initialZoom: 14.3,
                onTap: (_, _) => setState(() => _selected = null),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.tambayan.ph',
                ),
                MarkerLayer(
                  markers: [
                    ...spotItems
                        .where(
                          (spot) =>
                              spot.latitude != null && spot.longitude != null,
                        )
                        .map(
                          (spot) => Marker(
                            point: LatLng(spot.latitude!, spot.longitude!),
                            width: 68,
                            height: 74,
                            child: GestureDetector(
                              onTap: () => setState(() => _selected = spot),
                              child: Column(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: spot.category == 'Cafe'
                                          ? AppColors.secondary
                                          : AppColors.primary,
                                      borderRadius: BorderRadius.circular(13),
                                      boxShadow: const [
                                        BoxShadow(
                                          color: Colors.black26,
                                          blurRadius: 5,
                                          offset: Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                    child: Icon(
                                      spot.category == 'Cafe'
                                          ? Icons.local_cafe
                                          : Icons.menu_book,
                                      color: AppColors.text,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 5,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      spot.name,
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    if (_userLocation != null)
                      Marker(
                        point: _userLocation!,
                        width: 24,
                        height: 24,
                        child: Container(
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                            boxShadow: const [
                              BoxShadow(color: Colors.black26, blurRadius: 8),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
                RichAttributionWidget(
                  attributions: [
                    TextSourceAttribution(
                      '© OpenStreetMap contributors',
                      onTap: () {},
                    ),
                  ],
                ),
              ],
            ),
            Positioned(
              top: 14,
              left: 16,
              right: 16,
              child: Column(
                children: [
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Search for a spot...',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Row(
                          children: [
                            _TogglePill(
                              label: 'Map',
                              icon: Icons.map_outlined,
                              selected: true,
                              onTap: () {},
                            ),
                            _TogglePill(
                              label: 'List',
                              icon: Icons.list,
                              selected: false,
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SpotsListScreen(),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (spots.hasError)
                        const Icon(Icons.cloud_off, color: Colors.red),
                      if (spots.isLoading)
                        const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      if (spotItems.isNotEmpty) _countPill(spotItems.length),
                    ],
                  ),
                ],
              ),
            ),
            if (_locationMessage != null)
              Positioned(
                left: 16,
                right: 78,
                bottom: _selected == null ? 86 : 350,
                child: Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _locationMessage!,
                      style: const TextStyle(color: AppColors.text),
                    ),
                  ),
                ),
              ),
            Positioned(
              right: 18,
              bottom: _selected == null ? 88 : 350,
              child: FloatingActionButton.small(
                heroTag: 'locate',
                onPressed: _locating ? null : _locate,
                child: _locating
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
            ),
            Positioned(
              right: 18,
              bottom: _selected == null ? 142 : 404,
              child: FloatingActionButton(
                heroTag: 'addSpotMap',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SpotFormScreen()),
                ),
                child: const Icon(Icons.add),
              ),
            ),
            Positioned(
              left: 16,
              bottom: 18,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .92),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Text(
                  '⌖  Diliman, Quezon City',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                ),
              ),
            ),
            if (spots.hasError)
              const Positioned(
                left: 16,
                right: 16,
                bottom: 58,
                child: Text(
                  'Could not load spots. Check your connection.',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            if (_selected case final selected?)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _SelectedSpotCard(
                  spot: selected,
                  onClose: () => setState(() => _selected = null),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _countPill(int count) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Text(
      '$count spots',
      style: const TextStyle(
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
    ),
  );
}

class _TogglePill extends StatelessWidget {
  const _TogglePill({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: onTap,
    icon: Icon(icon, size: 16),
    label: Text(label),
    style: TextButton.styleFrom(
      backgroundColor: selected ? AppColors.primary : Colors.transparent,
      foregroundColor: selected ? Colors.white : AppColors.text,
      visualDensity: VisualDensity.compact,
    ),
  );
}

class _SelectedSpotCard extends StatelessWidget {
  const _SelectedSpotCard({required this.spot, required this.onClose});
  final Spot spot;
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
    decoration: const BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
    ),
    child: SafeArea(
      top: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.center,
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.subtext.withValues(alpha: .4),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  spot.name,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(onPressed: onClose, icon: const Icon(Icons.close)),
            ],
          ),
          Text(
            '${spot.category} · ${spot.address.isEmpty ? 'Address not added' : spot.address}',
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot)),
            ),
            icon: const Icon(Icons.info_outline),
            label: const Text('Spot details'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
      ),
    ),
  );
}
