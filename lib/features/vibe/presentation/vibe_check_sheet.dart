import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../spots/domain/spot.dart';
import '../data/vibe_repository.dart';

Future<void> showVibeCheck(BuildContext context, Spot spot) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.mapBackground,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (_) => _VibeCheckSheet(spot: spot),
  );
}

class _VibeCheckSheet extends StatefulWidget {
  const _VibeCheckSheet({required this.spot});
  final Spot spot;
  @override
  State<_VibeCheckSheet> createState() => _VibeCheckSheetState();
}

class _VibeCheckSheetState extends State<_VibeCheckSheet> {
  bool _busy = false;
  String? _error;

  Future<void> _submit(String vibe) async {
    if (widget.spot.latitude == null || widget.spot.longitude == null) {
      setState(
        () => _error = 'This spot needs a pinned location before a vibe check can be used.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied)
        permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw StateError('Allow location access to check in at a spot.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      final meters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        widget.spot.latitude!,
        widget.spot.longitude!,
      );
      if (meters > 50) {
        // freebuff fixed this
        throw StateError(
          'You need to be within 50 m of this spot. You are about ${formatDistance(meters)} away.',
        );
      }
      await VibeRepository(
        FirebaseFirestore.instance,
        FirebaseAuth.instance,
      ).submit(widget.spot.id, vibe);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Thanks! The spot vibe is updated.')),
        );
      }
    } catch (error) {
      if (mounted) {
        // freebuff fixed this
        setState(
          () => _error = friendlyErrorMessage(
            error,
            fallback: 'Could not save your vibe check. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.mapPrimaryTint,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'How’s ${widget.spot.name} right now?',
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: AppColors.mapText,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            'Your check-in helps everyone find their vibe.',
            style: TextStyle(color: AppColors.mapSubtext),
          ),
          const SizedBox(height: 18),
          for (final vibe in const [
            (
              'Chill',
              'Relaxed and plenty of room',
              AppColors.vibeChillBackground,
              AppColors.vibeChillText,
            ),
            (
              'Moderate',
              'A little busy, still comfortable',
              AppColors.vibeModerateBackground,
              AppColors.vibeModerateText,
            ),
            (
              'Packed',
              'Busy and full of energy',
              AppColors.vibePackedBackground,
              AppColors.vibePackedText,
            ),
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: _busy
                      ? null
                      : () => _submit(vibe.$1.toLowerCase()),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: vibe.$3,
                    foregroundColor: vibe.$4,
                    side: BorderSide(color: vibe.$4.withValues(alpha: .35)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    '${vibe.$1}  ·  ${vibe.$2}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          if (_busy)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(8),
                child: CircularProgressIndicator(),
              ),
            ),
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 6),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.authErrorBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _error!,
                style: const TextStyle(color: AppColors.authErrorText),
              ),
            ),
          const SizedBox(height: 8),
          const Center(
            child: Text(
              'One check every 15 minutes · within 50 m',
              style: TextStyle(color: AppColors.mapSubtext, fontSize: 12),
            ),
          ),
        ],
      ),
    ),
  );
}
