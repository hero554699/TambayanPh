import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../spots/domain/spot.dart';
import '../../spots/presentation/spot_detail_screen.dart';
import '../../spots/presentation/spot_form_screen.dart';
import '../../spots/providers/spot_providers.dart';
import '../../profile/providers/settings_providers.dart';
import '../../vibe/presentation/vibe_check_sheet.dart';
import '../data/osm_place_search.dart';
import 'map_filters_screen.dart';
import 'map_location_permission_screen.dart';

const _diliman = LatLng(14.6536, 121.0685);
const _osmUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final _mapController = MapController();
  final _search = TextEditingController();
  final _placeSearch = OsmPlaceSearch();
  final _distance = const Distance();
  LatLng? _myLocation;
  OsmPlaceResult? _searchedPlace;
  List<OsmPlaceResult> _placeResults = const [];
  Spot? _selected;
  MapFilterOptions _filters = const MapFilterOptions();
  bool _listMode = false;
  bool _locationPromptShown = false;
  bool _searchingPlace = false;
  bool _mapReady = false;
  LatLng? _pendingMapCenter;
  double _pendingMapZoom = 14.5;

  @override
  void initState() {
    super.initState();
    _maybeOfferLocation();
  }

  Future<void> _maybeOfferLocation() async {
    if (_locationPromptShown) return;
    _locationPromptShown = true;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    LocationPermission permission;
    try {
      permission = await Geolocator.checkPermission();
    } catch (_) {
      return;
    }
    if (permission != LocationPermission.denied || !mounted) return;
    final location = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => const MapLocationPermissionScreen()),
    );
    if (location != null && mounted) _setLocation(location);
  }

  @override
  void dispose() {
    _search.dispose();
    _placeSearch.close();
    super.dispose();
  }

  void _setLocation(LatLng value) {
    setState(() => _myLocation = value);
    _moveMap(value, 15);
  }

  void _moveMap(LatLng point, double zoom) {
    if (!_mapReady) {
      _pendingMapCenter = point;
      _pendingMapZoom = zoom;
      return;
    }
    try {
      _mapController.move(point, zoom);
    } catch (_) {
      _pendingMapCenter = point;
      _pendingMapZoom = zoom;
    }
  }

  void _setListMode(bool value) {
    setState(() {
      _listMode = value;
      if (value) _mapReady = false;
    });
  }

  Future<void> _locateMe() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Allow location access to center the map on you.');
      }
      final current = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (mounted) _setLocation(LatLng(current.latitude, current.longitude));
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

  List<Spot> _matching(
    List<Spot> spots,
    MapFilterOptions filters, {
    bool useSearchText = true,
  }) {
    final query = useSearchText ? _search.text.trim().toLowerCase() : '';
    return spots.where((spot) {
      if (spot.status != 'active' || spot.visibility != 'public') return false;
      if (query.isNotEmpty &&
          ![
            spot.name,
            spot.category,
            spot.address,
            spot.description,
            ...spot.tags,
          ].join(' ').toLowerCase().contains(query))
        return false;
      if (filters.categories.isNotEmpty &&
          !_categoryMatches(spot, filters.categories))
        return false;
      if (!spot.tags.toSet().containsAll(filters.tags)) return false;
      if (filters.vibes.isNotEmpty &&
          !filters.vibes.contains((spot.activeVibeStatus ?? '').toLowerCase()))
        return false;
      if (filters.under150Only &&
          spot.priceRange != 'Free' &&
          spot.priceRange != 'Under ₱150')
        return false;
      if (filters.openNowOnly && !_isOpen(spot.hours)) return false;
      if (filters.maximumDistanceMeters < 4999) {
        final origin = _myLocation ?? _searchedPlace?.point;
        if (spot.latitude == null ||
            spot.longitude == null ||
            origin == null ||
            _distance.as(
                  LengthUnit.Meter,
                  origin,
                  LatLng(spot.latitude!, spot.longitude!),
                ) >
                filters.maximumDistanceMeters)
          return false;
      }
      return true;
    }).toList();
  }

  Future<void> _searchMapPlace() async {
    final query = _search.text.trim();
    if (_searchingPlace) return;
    if (query.length < 3) {
      _message('Type at least 3 characters to search the map.');
      return;
    }
    setState(() {
      _searchingPlace = true;
      _placeResults = const [];
    });
    try {
      final results = await _placeSearch.search(query);
      if (!mounted) return;
      if (results.isEmpty) {
        _message('No matching places found. Try adding a city or barangay.');
        return;
      }
      setState(() {
        _placeResults = results;
        _searchedPlace = results.first;
        _selected = null;
        if (_listMode) {
          _listMode = false;
          _mapReady = false;
        }
      });
      _moveMap(results.first.point, 17);
    } catch (_) {
      if (mounted) {
        _message('Map search failed. Check your internet and try again.');
      }
    } finally {
      if (mounted) setState(() => _searchingPlace = false);
    }
  }

  void _choosePlace(OsmPlaceResult place) {
    setState(() {
      _searchedPlace = place;
      _placeResults = const [];
      _selected = null;
      if (_listMode) {
        _listMode = false;
        _mapReady = false;
      }
    });
    _moveMap(place.point, 17);
  }

  bool _categoryMatches(Spot spot, Set<String> categories) {
    final category = spot.category.toLowerCase();
    return categories.any((value) {
      final normalized = value.toLowerCase();
      if (normalized == 'kanto eats')
        return category == 'cafe' || category == 'food';
      if (normalized == 'cafe / food')
        return category == 'cafe' || category == 'food';
      return normalized == category;
    });
  }

  bool _isOpen(String hours) {
    final value = hours.toLowerCase().trim();
    if (value.isEmpty || value == 'hours not set') return false;
    if (value.contains('24 hour') ||
        value.contains('24/7') ||
        value == 'always open')
      return true;
    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s*[-–to]+\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm)',
    ).firstMatch(value);
    if (match == null) return false;
    int minutes(int h, String? m, String meridiem) {
      var hour = h % 12;
      if (meridiem == 'pm') hour += 12;
      return hour * 60 + int.parse(m ?? '0');
    }

    final now = DateTime.now();
    final current = now.hour * 60 + now.minute;
    final start = minutes(int.parse(match[1]!), match[2], match[3]!);
    final end = minutes(int.parse(match[4]!), match[5], match[6]!);
    return end < start
        ? current >= start || current <= end
        : current >= start && current <= end;
  }

  Future<void> _openFilters(List<Spot> all) async {
    final result = await Navigator.of(context).push<MapFilterOptions>(
      MaterialPageRoute(
        builder: (_) => MapFiltersScreen(
          initialFilters: _filters,
          countMatching: (filters) => _matching(all, filters).length,
        ),
      ),
    );
    if (result != null && mounted)
      setState(() {
        _filters = result;
        _selected = null;
      });
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openDirections(Spot spot) async {
    try {
      final query = spot.address.isEmpty
          ? spot.name
          : '${spot.name}, ${spot.address}';
      final coordinates = spot.latitude == null || spot.longitude == null
          ? null
          : '${spot.latitude},${spot.longitude}';
      final Uri uri;
      if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) {
        uri = Uri.https('www.google.com', '/maps/search/', {
          'api': '1',
          'query': coordinates ?? query,
        });
      } else if (Platform.isAndroid) {
        final mapQuery = coordinates == null
            ? query
            : '$coordinates(${spot.name})';
        uri = Uri(scheme: 'geo', path: '0,0', queryParameters: {'q': mapQuery});
      } else if (coordinates != null) {
        uri = Uri.https('maps.apple.com', '/', {
          'll': coordinates,
          'q': spot.name,
        });
      } else {
        uri = Uri.https('maps.apple.com', '/', {'q': query});
      }
      if (spot.latitude != null && spot.longitude != null) {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened && mounted)
          _message('Could not open a maps app on this device.');
      } else if (spot.address.isNotEmpty) {
        final opened = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
        if (!opened && mounted)
          _message('Could not open a maps app on this device.');
      } else {
        _message('This spot has no location or address yet.');
      }
    } catch (_) {
      if (mounted) _message('Could not open a maps app on this device.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final spotsAsync = ref.watch(publicSpotsProvider);
    final themePreference =
        ref.watch(nightThemePreferenceProvider).value ?? 'Auto';
    final hour = DateTime.now().hour;
    final night =
        themePreference == 'On' ||
        (themePreference == 'Auto' && (hour >= 18 || hour < 5));
    return spotsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        body: _ErrorState(onRetry: () => ref.invalidate(publicSpotsProvider)),
      ),
      data: (allSpots) {
        final spots = _matching(
          allSpots,
          _filters,
          useSearchText: _searchedPlace == null,
        );
        return Scaffold(
          backgroundColor: night
              ? AppColors.nightMapBackground
              : AppColors.mapBackground,
          body: SafeArea(
            child: Stack(
              children: [
                if (_listMode)
                  Positioned.fill(
                    top: 164,
                    child: _ExploreList(
                      spots: spots,
                      onSelect: (spot) {
                        setState(() {
                          _selected = spot;
                          _listMode = false;
                          _mapReady = false;
                        });
                        if (spot.latitude != null && spot.longitude != null) {
                          _moveMap(LatLng(spot.latitude!, spot.longitude!), 15);
                        }
                      },
                      night: night,
                    ),
                  )
                else
                  _map(spots, night),
                Positioned(
                  top: 12,
                  left: 16,
                  right: 16,
                  child: _topControls(night),
                ),
                if (!_listMode)
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 86,
                    child: Row(
                      children: [
                        if (_myLocation != null || _searchedPlace != null)
                          if (_myLocation != null || _searchedPlace != null)
                            _locationPill(night),
                        const Spacer(),
                        _roundAction(Icons.my_location, _locateMe, night),
                        const SizedBox(width: 10),
                        _roundAction(Icons.add, _addSpot, night, primary: true),
                      ],
                    ),
                  ),
                if (_listMode)
                  Positioned(
                    right: 16,
                    bottom: 86,
                    child: _roundAction(
                      Icons.add,
                      _addSpot,
                      night,
                      primary: true,
                    ),
                  ),
                if (!_listMode && _selected != null)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: _selectedSheet(_selected!, night),
                  ),
                if (!_listMode && _selected == null && night)
                  Positioned(left: 16, bottom: 145, child: _nightTip()),
                if (!_listMode &&
                    spots.isNotEmpty &&
                    spots.every(
                      (spot) => spot.latitude == null || spot.longitude == null,
                    ))
                  const Positioned(
                    left: 24,
                    right: 24,
                    bottom: 150,
                    child: _MapLocationHint(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _map(List<Spot> spots, bool night) => FlutterMap(
    mapController: _mapController,
    options: MapOptions(
      initialCenter: _diliman,
      initialZoom: 14.5,
      onMapReady: () {
        _mapReady = true;
        final pendingCenter = _pendingMapCenter;
        if (pendingCenter != null) {
          _pendingMapCenter = null;
          _moveMap(pendingCenter, _pendingMapZoom);
        }
      },
      onTap: (_, __) => setState(() => _selected = null),
    ),
    children: [
      TileLayer(
        urlTemplate: _osmUrl,
        userAgentPackageName: 'com.herocamillus.tambayan_ph',
        tileBuilder: night ? _darkTile : null,
      ),
      if (_myLocation != null)
        CircleLayer(
          circles: [
            CircleMarker(
              point: _myLocation!,
              radius: 27,
              useRadiusInMeter: false,
              color: AppColors.mapPrimary.withValues(alpha: .16),
              borderStrokeWidth: 0,
            ),
            CircleMarker(
              point: _myLocation!,
              radius: 7,
              useRadiusInMeter: false,
              color: AppColors.mapPrimary,
              borderColor: Colors.white,
              borderStrokeWidth: 3,
            ),
          ],
        ),
      MarkerLayer(
        markers: [
          for (final spot in _spotsWithPendingSelection(
            spots,
          ).where((s) => s.latitude != null && s.longitude != null))
            Marker(
              point: LatLng(spot.latitude!, spot.longitude!),
              width: 92,
              height: 74,
              child: _SpotMarker(
                spot: spot,
                selected: _selected?.id == spot.id,
                night: night,
                onTap: () => setState(() => _selected = spot),
              ),
            ),
          if (_searchedPlace != null)
            Marker(
              point: _searchedPlace!.point,
              width: 178,
              height: 86,
              child: _PlaceSearchMarker(name: _searchedPlace!.name),
            ),
        ],
      ),
      const RichAttributionWidget(
        attributions: [TextSourceAttribution('© OpenStreetMap contributors')],
      ),
    ],
  );

  List<Spot> _spotsWithPendingSelection(List<Spot> spots) {
    final selected = _selected;
    if (selected == null ||
        selected.visibility != 'public' ||
        spots.any((spot) => spot.id == selected.id)) {
      return spots;
    }
    return [...spots, selected];
  }

  Widget _darkTile(BuildContext context, Widget tileWidget, TileImage tile) =>
      ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          .32,
          0,
          0,
          0,
          0,
          0,
          .38,
          0,
          0,
          4,
          0,
          0,
          .35,
          0,
          7,
          0,
          0,
          0,
          1,
          0,
        ]),
        child: tileWidget,
      );

  Widget _topControls(bool night) => Column(
    children: [
      Container(
        height: 48,
        decoration: _surface(night),
        child: TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onSubmitted: (_) => _searchMapPlace(),
          onChanged: (_) => setState(() {
            _selected = null;
            _searchedPlace = null;
            _placeResults = const [];
          }),
          style: TextStyle(color: night ? Colors.white : AppColors.mapText),
          decoration: InputDecoration(
            hintText: 'Search spots or places…',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: night ? AppColors.nightMapSurface : AppColors.mapCard,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
            hintStyle: TextStyle(
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Search map',
                  onPressed: _searchingPlace ? null : _searchMapPlace,
                  icon: _searchingPlace
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.arrow_forward),
                ),
                if (_search.text.isNotEmpty)
                  IconButton(
                    tooltip: 'Clear search',
                    onPressed: () {
                      _search.clear();
                      setState(() {
                        _searchedPlace = null;
                        _placeResults = const [];
                      });
                    },
                    icon: const Icon(Icons.close),
                  ),
              ],
            ),
          ),
        ),
      ),
      if (_placeResults.isNotEmpty)
        Container(
          constraints: const BoxConstraints(maxHeight: 190),
          margin: const EdgeInsets.only(top: 4),
          decoration: BoxDecoration(
            color: night ? AppColors.nightMapSurface : Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
          ),
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: _placeResults.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, index) => ListTile(
              dense: true,
              leading: const Icon(
                Icons.place_outlined,
                color: AppColors.mapPrimary,
              ),
              title: Text(
                _placeResults[index].name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: night ? Colors.white : AppColors.mapText,
                ),
              ),
              onTap: () => _choosePlace(_placeResults[index]),
            ),
          ),
        ),
      const SizedBox(height: 8),
      Row(
        children: [
          Container(
            decoration: _surface(night),
            padding: const EdgeInsets.all(3),
            child: Row(
              children: [
                _segmented(
                  'Map',
                  !_listMode,
                  Icons.map_outlined,
                  () => _setListMode(false),
                  night,
                ),
                _segmented(
                  'List',
                  _listMode,
                  Icons.view_list,
                  () => _setListMode(true),
                  night,
                ),
              ],
            ),
          ),
          const Spacer(),
          TextButton.icon(
            onPressed: () =>
                _openFilters(ref.read(publicSpotsProvider).value ?? const []),
            icon: const Icon(Icons.tune, size: 17),
            label: const Text('Filters'),
            style: TextButton.styleFrom(
              backgroundColor: night ? AppColors.nightMapSurface : Colors.white,
              foregroundColor: night ? Colors.white : AppColors.mapPrimary,
              shape: const StadiumBorder(),
            ),
          ),
        ],
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _listMode
              ? [
                  _quickChip(
                    'All spots',
                    _filters.categories.isEmpty,
                    () => setState(
                      () => _filters = _filters.copyWith(categories: {}),
                    ),
                    night,
                  ),
                  _quickChip(
                    'Study Hub',
                    _filters.categories.contains('Study Hub'),
                    () => _quickCategory('Study Hub'),
                    night,
                  ),
                  _quickChip(
                    'Kanto Eats',
                    _filters.categories.contains('Kanto Eats'),
                    () => _quickCategory('Kanto Eats'),
                    night,
                  ),
                ]
              : [
                  _quickChip(
                    'Open now',
                    _filters.openNowOnly,
                    () => setState(
                      () => _filters = _filters.copyWith(
                        openNowOnly: !_filters.openNowOnly,
                      ),
                    ),
                    night,
                  ),
                  _quickChip(
                    'Has outlets',
                    _filters.tags.contains('Has outlets'),
                    () => _quickTag('Has outlets'),
                    night,
                  ),
                  _quickChip(
                    'Fast Wi-Fi',
                    _filters.tags.contains('Fast Wi-Fi'),
                    () => _quickTag('Fast Wi-Fi'),
                    night,
                  ),
                  _quickChip(
                    'Pet-friendly',
                    _filters.tags.contains('Pet-friendly'),
                    () => _quickTag('Pet-friendly'),
                    night,
                  ),
                  _quickChip(
                    'Under ₱150',
                    _filters.under150Only,
                    () => setState(
                      () => _filters = _filters.copyWith(
                        under150Only: !_filters.under150Only,
                      ),
                    ),
                    night,
                  ),
                ],
        ),
      ),
    ],
  );

  void _quickTag(String tag) {
    final next = {..._filters.tags};
    if (!next.add(tag)) next.remove(tag);
    setState(() => _filters = _filters.copyWith(tags: next));
  }

  void _quickCategory(String category) {
    final next = {..._filters.categories};
    if (!next.add(category)) next.remove(category);
    setState(() => _filters = _filters.copyWith(categories: next));
  }

  Widget _segmented(
    String label,
    bool active,
    IconData icon,
    VoidCallback onTap,
    bool night,
  ) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(30),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: active
            ? (night ? AppColors.nightMapPin : AppColors.mapPrimary)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Row(
        children: [
          Icon(
            icon,
            size: 14,
            color: active
                ? Colors.white
                : (night ? Colors.white70 : AppColors.mapSubtext),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: active
                  ? Colors.white
                  : (night ? Colors.white70 : AppColors.mapSubtext),
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _quickChip(
    String label,
    bool active,
    VoidCallback onTap,
    bool night,
  ) => Padding(
    padding: const EdgeInsets.only(right: 6, top: 6),
    child: ActionChip(
      onPressed: onTap,
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: active
              ? AppColors.mapPrimary
              : (night ? Colors.white : AppColors.mapText),
        ),
      ),
      backgroundColor: active
          ? AppColors.mapPrimaryTint
          : (night ? AppColors.nightMapSurface : Colors.white),
      side: BorderSide(
        color: active ? AppColors.mapPrimary : Colors.transparent,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      visualDensity: VisualDensity.compact,
      shape: const StadiumBorder(),
    ),
  );

  Widget _locationPill(bool night) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: _surface(night),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.location_on_outlined,
          size: 16,
          color: night ? AppColors.nightMapPin : AppColors.mapPrimary,
        ),
        const SizedBox(width: 5),
        Text(
          _searchedPlace?.name.split(',').first ??
              (_myLocation == null ? 'Map area' : 'My location'),
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            color: night ? Colors.white : AppColors.mapText,
          ),
        ),
      ],
    ),
  );

  Widget _roundAction(
    IconData icon,
    VoidCallback onTap,
    bool night, {
    bool primary = false,
  }) => Material(
    color: primary
        ? AppColors.mapPrimary
        : (night ? AppColors.nightMapSurface : Colors.white),
    shape: const CircleBorder(),
    elevation: 4,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: SizedBox(
        width: 48,
        height: 48,
        child: Icon(
          icon,
          color: primary
              ? Colors.white
              : (night ? Colors.white : AppColors.mapPrimary),
        ),
      ),
    ),
  );

  BoxDecoration _surface(bool night) => BoxDecoration(
    color: night
        ? AppColors.nightMapSurface.withValues(alpha: .95)
        : AppColors.mapCard,
    borderRadius: BorderRadius.circular(16),
    boxShadow: night
        ? null
        : [
            BoxShadow(
              color: Colors.black.withValues(alpha: .08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
  );

  String _displayHours(String hours) {
    final value = hours.trim();
    if (value.toLowerCase() == '24 hours' ||
        value.toLowerCase().contains('24/7')) {
      return 'Open 24 hours';
    }
    if (value.startsWith('Daily, ')) {
      return 'Daily · ${value.substring('Daily, '.length)}';
    }
    return value;
  }

  Widget _selectedSheet(Spot spot, bool night) => Container(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
    decoration: BoxDecoration(
      color: night ? AppColors.nightMapSurface : AppColors.mapBackground,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .18),
          blurRadius: 18,
          offset: const Offset(0, -5),
        ),
      ],
    ),
    child: SafeArea(
      top: false,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: night ? Colors.white38 : Colors.black26,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spot.name,
                      style: TextStyle(
                        fontSize: 24,
                        height: 1.1,
                        fontWeight: FontWeight.w900,
                        color: night ? Colors.white : AppColors.mapText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_categoryLabel(spot.category)} · ${_distanceLabel(spot)}',
                      style: TextStyle(
                        fontSize: 12,
                        color: night ? Colors.white70 : AppColors.mapSubtext,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => setState(() => _selected = null),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          if ((spot.activeVibeStatus ?? '').isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: _vibeBadge(spot.activeVibeStatus!),
            ),
          if (spot.hours.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _displayHours(spot.hours),
              style: const TextStyle(
                color: AppColors.mapPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
          if (spot.description.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              spot.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: night ? Colors.white70 : AppColors.mapSubtext,
              ),
            ),
          ],
          if (spot.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              children: spot.tags
                  .take(3)
                  .map((tag) => _smallTag(tag, night))
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton.icon(
              onPressed: () => _openDirections(spot),
              icon: const Icon(Icons.near_me_outlined),
              label: const Text('Get directions'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.mapPrimary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SpotDetailScreen(
                    spot: spot,
                    origin: _myLocation ?? _searchedPlace?.point,
                  ),
                ),
              ),
              icon: const Icon(Icons.info_outline, size: 18),
              label: const Text('Spot details and reviews'),
              style: OutlinedButton.styleFrom(
                foregroundColor: night ? Colors.white : AppColors.mapPrimary,
                side: BorderSide(
                  color: night ? Colors.white38 : AppColors.mapPrimaryTint,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: FilledButton.icon(
              onPressed: () => showVibeCheck(context, spot),
              icon: const Icon(Icons.chat_bubble_outline),
              label: const Text('Vibe check'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.mapSecondary,
                foregroundColor: AppColors.mapText,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _smallTag(String tag, bool night) => Chip(
    label: Text(tag, style: const TextStyle(fontSize: 10)),
    visualDensity: VisualDensity.compact,
    backgroundColor: night
        ? AppColors.nightMapBackground
        : AppColors.mapPrimaryTint,
    side: BorderSide.none,
  );
  String _distanceLabel(Spot spot) {
    if (spot.latitude == null || spot.longitude == null)
      return spot.address.isEmpty ? 'distance unavailable' : spot.address;
    final origin = _myLocation ?? _searchedPlace?.point;
    if (origin == null) return 'Distance unavailable';
    final meters = _distance.as(
      LengthUnit.Meter,
      origin,
      LatLng(spot.latitude!, spot.longitude!),
    );
    // freebuff fixed this
    return '${formatDistance(meters)} away';
  }

  Widget _nightTip() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
    decoration: BoxDecoration(
      color: AppColors.nightMapSurface,
      borderRadius: BorderRadius.circular(30),
    ),
    child: const Text(
      '🌙 Still awake?',
      style: TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  Future<void> _addSpot() async {
    final created = await Navigator.of(context)
        .push<Spot>(MaterialPageRoute(builder: (_) => const SpotFormScreen()));
    if (created == null || !mounted) return;
    ref.invalidate(publicSpotsProvider);
    if (created.visibility != 'public') {
      _message('Hideout saved. You can find it in the Hideouts tab.');
      return;
    }
    final wasListMode = _listMode;
    setState(() {
      _filters = const MapFilterOptions();
      _search.clear();
      _searchedPlace = null;
      _placeResults = const [];
      _listMode = false;
      if (wasListMode) _mapReady = false;
      _selected = created;
    });
    if (created.latitude != null && created.longitude != null) {
      _moveMap(LatLng(created.latitude!, created.longitude!), 16);
    }
  }
}

class _SpotMarker extends StatelessWidget {
  const _SpotMarker({
    required this.spot,
    required this.selected,
    required this.night,
    required this.onTap,
  });
  final Spot spot;
  final bool selected;
  final bool night;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Column(
      children: [
        Container(
          width: 39,
          height: 39,
          decoration: BoxDecoration(
            color: spot.category == 'Study Hub'
                ? AppColors.mapPrimary
                : AppColors.mapSecondary,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: selected ? Colors.white : Colors.transparent,
              width: 2,
            ),
            boxShadow: const [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 7,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Icon(
            _categoryIcon(spot.category),
            color: spot.category == 'Study Hub'
                ? Colors.white
                : AppColors.mapText,
            size: 20,
          ),
        ),
        Container(
          margin: const EdgeInsets.only(top: 3),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: night ? AppColors.nightMapSurface : Colors.white,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            spot.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9,
              color: night ? Colors.white : AppColors.mapText,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class _PlaceSearchMarker extends StatelessWidget {
  const _PlaceSearchMarker({required this.name});
  final String name;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        constraints: const BoxConstraints(maxWidth: 170),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 5)],
        ),
        child: Text(
          name.split(',').first,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w800),
        ),
      ),
      const Icon(Icons.location_pin, size: 44, color: AppColors.authError),
    ],
  );
}

class _ExploreList extends StatelessWidget {
  const _ExploreList({
    required this.spots,
    required this.onSelect,
    required this.night,
  });
  final List<Spot> spots;
  final ValueChanged<Spot> onSelect;
  final bool night;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
    children: [
      if (spots.isNotEmpty) ...[
        Text('Chill right now', style: _heading(night)),
        const SizedBox(height: 10),
        SizedBox(
          height: 190,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: spots.length.clamp(0, 8),
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, i) => _SpotPhotoCard(
              spot: spots[i],
              onTap: () => onSelect(spots[i]),
              night: night,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text('Nearby', style: _heading(night)),
        const SizedBox(height: 8),
        for (final spot in spots)
          _NearbySpot(spot: spot, onTap: () => onSelect(spot), night: night),
      ],
      if (spots.isEmpty) const _NoSpots(),
    ],
  );
}

class _SpotPhotoCard extends StatelessWidget {
  const _SpotPhotoCard({
    required this.spot,
    required this.onTap,
    required this.night,
  });
  final Spot spot;
  final VoidCallback onTap;
  final bool night;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 184,
    child: Card(
      color: night ? AppColors.nightMapSurface : Colors.white,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 84,
              width: double.infinity,
              child: _spotImage(spot, BoxFit.cover),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 8, 5),
              child: Text(
                spot.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  color: night ? Colors.white : AppColors.mapText,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Text(
                _categoryLabel(spot.category),
                style: TextStyle(
                  fontSize: 10,
                  color: night ? Colors.white60 : AppColors.mapSubtext,
                ),
              ),
            ),
            if (spot.visibility == 'public')
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 2, 8, 0),
                child: Text(
                  'by ${spot.ownerName?.trim().isNotEmpty == true ? spot.ownerName : 'spot owner'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    color: night ? Colors.white54 : AppColors.mapSubtext,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 1, 8, 6),
              child: spot.activeVibeStatus == null
                  ? const SizedBox.shrink()
                  : _vibeBadge(spot.activeVibeStatus!),
            ),
          ],
        ),
      ),
    ),
  );
}

class _NearbySpot extends StatelessWidget {
  const _NearbySpot({
    required this.spot,
    required this.onTap,
    required this.night,
  });
  final Spot spot;
  final VoidCallback onTap;
  final bool night;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(vertical: 3),
    onTap: onTap,
    leading: ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: 52,
        height: 52,
        child: _spotImage(spot, BoxFit.cover),
      ),
    ),
    title: Text(
      spot.name,
      style: TextStyle(
        fontWeight: FontWeight.w900,
        color: night ? Colors.white : AppColors.mapText,
      ),
    ),
    subtitle: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          spot.address.isEmpty
              ? _categoryLabel(spot.category)
              : '${_categoryLabel(spot.category)} · ${spot.address}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: night ? Colors.white60 : AppColors.mapSubtext,
            fontSize: 11,
          ),
        ),
        if (spot.visibility == 'public')
          Text(
            'Posted by ${spot.ownerName?.trim().isNotEmpty == true ? spot.ownerName : 'spot owner'}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: night ? Colors.white54 : AppColors.mapSubtext,
              fontSize: 10,
            ),
          ),
      ],
    ),
    trailing: const Icon(Icons.chevron_right),
  );
}

Widget _spotImage(Spot spot, BoxFit fit) {
  if (spot.photoUrls.isEmpty) return _spotPhotoPlaceholder(spot);
  return Image.network(
    spot.photoUrls.first,
    fit: fit,
    errorBuilder: (_, __, ___) => _spotPhotoPlaceholder(spot),
  );
}

Widget _spotPhotoPlaceholder(Spot spot) => Container(
  color: AppColors.mapPrimaryTint,
  alignment: Alignment.center,
  child: Icon(
    _categoryIcon(spot.category),
    color: AppColors.mapPrimary,
    size: 30,
  ),
);

String _categoryLabel(String category) => switch (category) {
  'Cafe' || 'Food' => 'Kanto Eats',
  'Study Hub' => 'Study Hub',
  _ => category,
};

Widget _vibeBadge(String vibe) {
  final (background, foreground) = switch (vibe.toLowerCase()) {
    'packed' => (AppColors.vibePackedBackground, AppColors.vibePackedText),
    'moderate' => (
      AppColors.vibeModerateBackground,
      AppColors.vibeModerateText,
    ),
    _ => (AppColors.vibeChillBackground, AppColors.vibeChillText),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      vibe,
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: foreground,
      ),
    ),
  );
}

TextStyle _heading(bool night) => TextStyle(
  fontSize: 20,
  fontWeight: FontWeight.w900,
  color: night ? Colors.white : AppColors.mapText,
);
IconData _categoryIcon(String category) => switch (category) {
  'Study Hub' => Icons.menu_book_outlined,
  'Cafe' => Icons.local_cafe_outlined,
  'Food' => Icons.restaurant_outlined,
  'Park' => Icons.park_outlined,
  _ => Icons.place_outlined,
};

class _NoSpots extends StatelessWidget {
  const _NoSpots();
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28),
    child: Column(
      children: [
        const Icon(Icons.place_outlined, size: 38, color: AppColors.mapPrimary),
        const SizedBox(height: 8),
        const Text(
          'No spots match yet',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        Text(
          'Try changing your search or filters.',
          style: TextStyle(color: AppColors.mapSubtext, fontSize: 12),
        ),
      ],
    ),
  );
}

class _MapLocationHint extends StatelessWidget {
  const _MapLocationHint();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: AppColors.mapCard.withValues(alpha: .95),
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 10),
      ],
    ),
    child: const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.info_outline, color: AppColors.mapPrimary, size: 19),
        SizedBox(width: 9),
        Expanded(
          child: Text(
            'These spots need a pinned location to appear on the map. They’re still available in List.',
            style: TextStyle(fontSize: 12, color: AppColors.mapText),
          ),
        ),
      ],
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 44,
            color: AppColors.mapPrimary,
          ),
          const SizedBox(height: 12),
          const Text(
            'Could not load spots',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          const SizedBox(height: 8),
          const Text(
            'Check your connection and try again.',
            textAlign: TextAlign.center,
          ),
          TextButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}
