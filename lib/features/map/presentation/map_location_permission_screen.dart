import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';

class MapLocationPermissionScreen extends StatefulWidget {
  const MapLocationPermissionScreen({super.key});

  @override
  State<MapLocationPermissionScreen> createState() =>
      _MapLocationPermissionScreenState();
}

class _MapLocationPermissionScreenState
    extends State<MapLocationPermissionScreen> {
  bool _loading = false;

  Future<void> _allowLocation() async {
    setState(() => _loading = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw StateError('Turn on location services, then try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        final openSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Location permission is off'),
            content: const Text(
              'You can enable location access in app settings. Your spots are still available without it.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Not now'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Open settings'),
              ),
            ],
          ),
        );
        if (openSettings == true) await Geolocator.openAppSettings();
        return;
      }
      if (permission == LocationPermission.denied) {
        throw StateError('Location permission was not granted.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      Navigator.of(context).pop(LatLng(position.latitude, position.longitude));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // freebuff fixed this
            content: Text(
              'Could not get your location. ${friendlyErrorMessage(error, fallback: 'Please try again.')}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    body: SafeArea(
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
              child: SizedBox(
                width: 44,
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: AppColors.mapText,
                    side: const BorderSide(color: AppColors.mapPrimaryTint),
                    shape: const CircleBorder(),
                  ),
                  child: const Icon(Icons.arrow_back, size: 20),
                ),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(28, 12, 28, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Image.asset(
                      'assets/images/map/location_illustration.png',
                      width: 334,
                      height: 278,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'CLOSER THAN YOU THINK.',
                    style: TextStyle(
                      color: AppColors.mapPrimary,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.4,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Your next hangout, just around the corner.',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      color: AppColors.mapText,
                      fontWeight: FontWeight.w900,
                      height: 1.08,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Allow location to find nearby spots and walking directions.',
                    style: TextStyle(color: AppColors.mapSubtext, height: 1.4),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.mapPrimaryTint,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          color: AppColors.mapPrimary,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Your live location stays private. Other people can’t see it.',
                            style: TextStyle(
                              color: AppColors.mapPrimary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 0, 28, 8),
            child: Column(
              children: [
                FilledButton.icon(
                  onPressed: _loading ? null : _allowLocation,
                  icon: _loading
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.arrow_forward),
                  label: Text(
                    _loading ? 'Finding your location…' : 'Allow location  →',
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mapPrimary,
                    minimumSize: const Size.fromHeight(56),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton(
                  onPressed: _loading
                      ? null
                      : () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.mapText,
                    minimumSize: const Size.fromHeight(48),
                    side: const BorderSide(color: AppColors.mapPrimaryTint),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Not now',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'You can still explore by searching a place.',
                  style: TextStyle(fontSize: 11, color: AppColors.mapSubtext),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
