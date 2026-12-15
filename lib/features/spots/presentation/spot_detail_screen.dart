import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../reports/presentation/report_spot_sheet.dart';
import '../../reviews/domain/spot_review.dart';
import '../../reviews/presentation/review_form_screen.dart';
import '../../reviews/providers/review_providers.dart';
import '../../vibe/presentation/vibe_check_sheet.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import 'spot_form_screen.dart';

class SpotDetailScreen extends ConsumerStatefulWidget {
  const SpotDetailScreen({
    super.key,
    required this.spot,
    this.archived = false,
    this.origin,
  });

  final Spot spot;
  final bool archived;
  final LatLng? origin;

  @override
  ConsumerState<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends ConsumerState<SpotDetailScreen> {
  bool _busy = false;
  LatLng? _origin;
  int _photoIndex = 0;
  final _distance = const Distance();

  @override
  void initState() {
    super.initState();
    _origin = widget.origin;
    if (_origin == null) _loadCurrentLocation();
  }

  Future<void> _loadCurrentLocation() async {
    try {
      final permission = await Geolocator.checkPermission();
      if (permission != LocationPermission.always &&
          permission != LocationPermission.whileInUse) {
        return;
      }
      final position =
          await Geolocator.getLastKnownPosition() ??
          await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.low,
              timeLimit: Duration(seconds: 10),
            ),
          );
      if (mounted) {
        setState(() => _origin = LatLng(position.latitude, position.longitude));
      }
    } catch (_) {
      // Distance is optional when location is unavailable.
    }
  }

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SpotFormScreen(spot: widget.spot)),
    );
    if (saved == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _copyInvite() async {
    final token = widget.spot.inviteToken;
    if (token == null) {
      _message('Edit and save this hideout to create a new invite link.');
      return;
    }
    final link = Uri(
      scheme: 'tambayan',
      host: 'invite',
      path: '/${widget.spot.id}',
      queryParameters: {'token': token},
    );
    await Clipboard.setData(ClipboardData(text: link.toString()));
    if (mounted) _message('Invite link copied. Share it with a friend.');
  }

  Future<void> _confirmArchive() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: AppColors.mapBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.mapPrimaryTint,
                child: Icon(
                  Icons.archive_outlined,
                  color: AppColors.mapPrimary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Archive this spot?',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 12),
              const Text(
                'It will be hidden from the map and search. Your reviews and photos are kept, and you can restore it anytime from Profile > Archived.',
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pop(context, true),
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Archive'),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('Cancel'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed == true && mounted) await _status('archived');
  }

  Future<void> _status(String status) async {
    setState(() => _busy = true);
    try {
      await ref.read(spotRepositoryProvider).setStatus(widget.spot.id, status);
      ref.invalidate(publicSpotsProvider);
      ref.invalidate(archivedSpotsProvider);
      if (mounted) {
        _message(status == 'archived' ? 'Spot archived.' : 'Spot restored.');
        Navigator.of(context).pop();
      }
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        _message('Could not update spot. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this spot forever?'),
        content: const Text(
          'This permanently removes the spot and cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete forever'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(spotRepositoryProvider).delete(widget.spot.id);
      ref.invalidate(publicSpotsProvider);
      ref.invalidate(archivedSpotsProvider);
      if (mounted) {
        _message('Spot deleted.');
        Navigator.of(context).pop();
      }
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        _message('Could not delete spot. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _directions() async {
    final spot = widget.spot;
    final coordinates = spot.latitude == null || spot.longitude == null
        ? null
        : '${spot.latitude},${spot.longitude}';
    final query = spot.address.isEmpty
        ? spot.name
        : '${spot.name}, ${spot.address}';
    if (coordinates == null && spot.address.isEmpty) {
      _message('This spot has no pinned location or address yet.');
      return;
    }
    final app = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.mapBackground,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 2, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Open in…',
                      style: TextStyle(
                        color: AppColors.mapText,
                        fontSize: 23,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  IconButton.filledTonal(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _MapAppTile(
                title: 'Google Maps',
                icon: Icons.location_on_outlined,
                tint: AppColors.mapPrimaryTint,
                onTap: () => Navigator.pop(context, 'google'),
              ),
              const SizedBox(height: 9),
              _MapAppTile(
                title: 'Waze',
                icon: Icons.alt_route,
                tint: AppColors.mapTertiaryTint,
                onTap: () => Navigator.pop(context, 'waze'),
              ),
            ],
          ),
        ),
      ),
    );
    if (app == null || !mounted) return;
    try {
      final Uri uri;
      if (app == 'waze') {
        uri = Uri.https('waze.com', '/ul', {
          if (coordinates != null) 'll': coordinates else 'q': query,
          if (coordinates != null) 'navigate': 'yes',
        });
      } else {
        uri = Uri.https('www.google.com', '/maps/dir/', {
          'api': '1',
          'destination': coordinates ?? query,
        });
      }
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted)
        _message('Could not open a maps app on this device.');
    } catch (_) {
      if (mounted) _message('Could not open a maps app on this device.');
    }
  }

  Future<void> _writeReview() async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ReviewFormScreen(spot: widget.spot)),
    );
    if (mounted) ref.invalidate(spotReviewsProvider(widget.spot.id));
  }

  Future<void> _reportSpot() async {
    final submitted = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.mapBackground,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => ReportSpotSheet(spot: widget.spot),
    );
    if (submitted == true && mounted) {
      await showReportSentSheet(context, widget.spot.name);
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  String _distanceLabel(Spot spot) {
    if (_origin == null || spot.latitude == null || spot.longitude == null) {
      return 'Distance unavailable';
    }
    final meters = _distance.as(
      LengthUnit.Meter,
      _origin!,
      LatLng(spot.latitude!, spot.longitude!),
    );
    // freebuff fixed this
    return formatDistanceAndWalk(meters);
  }

  bool _isOpen(String hours) {
    final value = hours.toLowerCase();
    if (value.contains('24 hour') || value.contains('24/7')) return true;
    final match = RegExp(
      r'(\d{1,2})(?::(\d{2}))?\s*(am|pm)\s*[–-]\s*(\d{1,2})(?::(\d{2}))?\s*(am|pm)',
    ).firstMatch(value);
    if (match == null) return false;
    int mins(int h, String? m, String period) =>
        ((h % 12) + (period == 'pm' ? 12 : 0)) * 60 + int.parse(m ?? '0');
    final now = DateTime.now();
    final current = now.hour * 60 + now.minute;
    final start = mins(int.parse(match[1]!), match[2], match[3]!);
    final end = mins(int.parse(match[4]!), match[5], match[6]!);
    return end < start
        ? current >= start || current <= end
        : current >= start && current <= end;
  }

  @override
  Widget build(BuildContext context) {
    final spot = widget.spot;
    final isOwner = FirebaseAuth.instance.currentUser?.uid == spot.ownerId;
    final reviews = ref.watch(spotReviewsProvider(spot.id));
    final photos = spot.photoUrls;
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        top: false,
        child: Stack(
          children: [
            CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: MediaQuery.paddingOf(context).top + 20,
                  ),
                ),
                SliverToBoxAdapter(child: _photoHeader(photos)),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
                  sliver: SliverList.list(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              spot.name,
                              style: const TextStyle(
                                fontSize: 28,
                                height: 1.08,
                                fontWeight: FontWeight.w900,
                                color: AppColors.mapText,
                              ),
                            ),
                          ),
                          if ((spot.activeVibeStatus ?? '').isNotEmpty)
                            _VibeBadge(spot.activeVibeStatus!),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${_categoryLabel(spot.category)} · ${_distanceLabel(spot)}',
                        style: const TextStyle(
                          color: AppColors.mapSubtext,
                          fontSize: 13,
                        ),
                      ),
                      if (spot.visibility == 'public') ...[
                        const SizedBox(height: 4),
                        Text(
                          'Posted by ${spot.ownerName?.trim().isNotEmpty == true ? spot.ownerName : 'spot owner'}',
                          style: const TextStyle(
                            color: AppColors.mapSubtext,
                            fontSize: 12,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: _directions,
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
                        height: 46,
                        child: FilledButton.icon(
                          onPressed: () => showVibeCheck(context, spot),
                          icon: const Icon(Icons.chat_bubble_outline, size: 19),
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
                      if (spot.tags.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: spot.tags
                              .map(
                                (tag) => Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.mapCard,
                                    border: Border.all(
                                      color: AppColors.mapPrimaryTint,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    tag,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          const Icon(
                            Icons.access_time,
                            size: 17,
                            color: AppColors.mapPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isOpen(spot.hours)
                                ? _closingCopy(spot.hours)
                                : 'Closed now',
                            style: const TextStyle(
                              color: AppColors.mapPrimary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '· ${spot.hours}',
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.mapSubtext,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      const Divider(color: AppColors.mapPrimaryTint),
                      const SizedBox(height: 10),
                      if (spot.description.isNotEmpty) ...[
                        Text(
                          spot.description,
                          style: const TextStyle(
                            color: AppColors.mapText,
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (spot.address.isNotEmpty) ...[
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.place_outlined,
                              size: 18,
                              color: AppColors.mapPrimary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                spot.address,
                                style: const TextStyle(
                                  color: AppColors.mapSubtext,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                      ],
                      _reviewsSection(reviews),
                      if (isOwner) ...[
                        const SizedBox(height: 22),
                        const Divider(),
                        if (_busy) const LinearProgressIndicator(),
                        if (spot.visibility == 'secret' && !widget.archived)
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _copyInvite,
                            icon: const Icon(Icons.link),
                            label: const Text('Copy invite link'),
                          ),
                        if (widget.archived)
                          OutlinedButton.icon(
                            onPressed: _busy ? null : () => _status('active'),
                            icon: const Icon(Icons.unarchive_outlined),
                            label: const Text('Restore spot'),
                          )
                        else ...[
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _edit,
                            icon: const Icon(Icons.edit_outlined),
                            label: const Text('Edit spot'),
                          ),
                          OutlinedButton.icon(
                            onPressed: _busy ? null : _confirmArchive,
                            icon: const Icon(Icons.archive_outlined),
                            label: const Text('Archive spot'),
                          ),
                        ],
                        TextButton.icon(
                          onPressed: _busy ? null : _delete,
                          icon: const Icon(Icons.delete_outline),
                          label: const Text('Delete forever'),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 30,
              left: 20,
              child: _HeaderButton(
                icon: Icons.arrow_back,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
            Positioned(
              top: MediaQuery.paddingOf(context).top + 30,
              right: 20,
              child: PopupMenuButton<String>(
                onSelected: (value) => switch (value) {
                  'edit' => _edit(),
                  'copyInvite' => _copyInvite(),
                  'archive' => _confirmArchive(),
                  'restore' => _status('active'),
                  'report' => _reportSpot(),
                  _ => _delete(),
                },
                itemBuilder: (_) => [
                  if (isOwner && spot.visibility == 'secret' && !widget.archived)
                    const PopupMenuItem(
                      value: 'copyInvite',
                      child: Text('Copy invite link'),
                    ),
                  if (isOwner && !widget.archived)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Edit spot'),
                    ),
                  if (isOwner && !widget.archived)
                    const PopupMenuItem(
                      value: 'archive',
                      child: Text('Archive spot'),
                    ),
                  if (isOwner && widget.archived)
                    const PopupMenuItem(
                      value: 'restore',
                      child: Text('Restore spot'),
                    ),
                  if (isOwner)
                    const PopupMenuItem(
                      value: 'delete',
                      child: Text('Delete forever'),
                    ),
                  const PopupMenuItem(
                    value: 'report',
                    child: Text('Report spot'),
                  ),
                ],
                child: const _HeaderButton(icon: Icons.more_horiz),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _photoHeader(List<String> photos) => SizedBox(
    height: 202,
    child: photos.isEmpty
        ? _photoPlaceholder()
        : Stack(
            fit: StackFit.expand,
            children: [
              PageView.builder(
                itemCount: photos.length,
                onPageChanged: (index) => setState(() => _photoIndex = index),
                itemBuilder: (context, index) => GestureDetector(
                  onTap: () => _showPhotos(photos, index),
                  child: Image.network(
                    photos[index],
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _photoPlaceholder(),
                  ),
                ),
              ),
              Positioned(
                right: 20,
                bottom: 14,
                child: _PhotoViewerCount(
                  current: _photoIndex + 1,
                  total: photos.length,
                ),
              ),
            ],
          ),
  );

  Widget _photoPlaceholder() => Container(
    color: AppColors.mapSecondaryTint,
    alignment: Alignment.center,
    child: const Icon(
      Icons.photo_camera_back_outlined,
      size: 42,
      color: AppColors.mapPrimary,
    ),
  );

  Future<void> _showPhotos(List<String> photos, int initialPage) async {
    final pageController = PageController(initialPage: initialPage);
    var currentPage = initialPage;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setDialogState) => Dialog.fullscreen(
            backgroundColor: Colors.black,
            child: Stack(
              children: [
                PageView.builder(
                  controller: pageController,
                  itemCount: photos.length,
                  onPageChanged: (index) =>
                      setDialogState(() => currentPage = index),
                  itemBuilder: (_, index) => Center(
                    child: InteractiveViewer(
                      child: Image.network(
                        photos[index],
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image_outlined,
                          color: Colors.white70,
                          size: 48,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 12,
                  left: 20,
                  child: _PhotoViewerCount(
                    current: currentPage + 1,
                    total: photos.length,
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  right: 16,
                  child: IconButton.filledTonal(
                    onPressed: () => Navigator.pop(dialogContext),
                    icon: const Icon(Icons.close),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    } finally {
      pageController.dispose();
    }
  }

  Widget _reviewsSection(AsyncValue<List<SpotReview>> reviews) => reviews.when(
    loading: () => const Padding(
      padding: EdgeInsets.symmetric(vertical: 24),
      child: Center(child: CircularProgressIndicator()),
    ),
    error: (error, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Reviews',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        const Text(
          'Could not load reviews. Check your connection and try again.',
          style: TextStyle(color: AppColors.mapSubtext),
        ),
        TextButton(
          onPressed: () => ref.invalidate(spotReviewsProvider(widget.spot.id)),
          child: const Text('Retry'),
        ),
      ],
    ),
    data: (items) {
      final average = items.isEmpty
          ? 0.0
          : items.map((r) => r.rating).reduce((a, b) => a + b) / items.length;
      final myUid = FirebaseAuth.instance.currentUser?.uid;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Reviews',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (items.isNotEmpty)
                      Text(
                        '★ ${average.toStringAsFixed(1)}  ·  ${items.length} ${items.length == 1 ? 'review' : 'reviews'}',
                        style: const TextStyle(
                          color: Color(0xFF805B0A),
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
              ),
              TextButton(
                onPressed: _writeReview,
                child: Text(
                  items.any((r) => r.userId == myUid)
                      ? 'Edit your review'
                      : 'Write a review',
                ),
              ),
            ],
          ),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: AppColors.mapCard,
                border: Border.all(color: AppColors.mapPrimaryTint),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.chat_bubble_outline,
                    color: AppColors.mapPrimary,
                    size: 30,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'No reviews yet',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Share what it’s like to visit this spot.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mapSubtext, fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    onPressed: _writeReview,
                    child: const Text('Be the first to review'),
                  ),
                ],
              ),
            )
          else
            ...items.map(
              (review) => _ReviewCard(
                review: review,
                own: review.userId == myUid,
                onEdit: _writeReview,
              ),
            ),
        ],
      );
    },
  );

  String _categoryLabel(String category) => switch (category) {
    'Cafe' || 'Food' => 'Kanto Eats',
    _ => category,
  };

  String _closingCopy(String hours) {
    final match = RegExp(
      r'–\s*(\d{1,2}(?::\d{2})?\s*(?:am|pm))',
      caseSensitive: false,
    ).firstMatch(hours);
    return match == null ? 'Open now' : 'Open until ${match.group(1)}';
  }
}

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({required this.icon, this.onPressed});
  final IconData icon;
  final VoidCallback? onPressed;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const CircleBorder(),
    elevation: 2,
    child: SizedBox(
      width: 44,
      height: 44,
      child: IconButton(
        onPressed: onPressed,
        icon: Icon(icon, color: AppColors.mapText, size: 21),
      ),
    ),
  );
}

class _MapAppTile extends StatelessWidget {
  const _MapAppTile({
    required this.title,
    required this.icon,
    required this.tint,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final Color tint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.mapCard,
    borderRadius: BorderRadius.circular(15),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 35,
              height: 35,
              decoration: BoxDecoration(
                color: tint,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.mapPrimary, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.mapText,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mapSubtext),
          ],
        ),
      ),
    ),
  );
}

class _PhotoViewerCount extends StatelessWidget {
  const _PhotoViewerCount({required this.current, required this.total});
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: AppColors.mapText,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Text(
      '$current / $total',
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _VibeBadge extends StatelessWidget {
  const _VibeBadge(this.value);
  final String value;
  @override
  Widget build(BuildContext context) {
    final colors = switch (value.toLowerCase()) {
      'packed' => (
        AppColors.vibePackedBackground,
        AppColors.vibePackedText,
        AppColors.vibePackedDot,
      ),
      'moderate' => (
        AppColors.vibeModerateBackground,
        AppColors.vibeModerateText,
        AppColors.vibeModerateDot,
      ),
      _ => (
        AppColors.vibeChillBackground,
        AppColors.vibeChillText,
        AppColors.vibeChillDot,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: colors.$3, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            value,
            style: TextStyle(
              color: colors.$2,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard({
    required this.review,
    required this.own,
    required this.onEdit,
  });
  final SpotReview review;
  final bool own;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final initials = review.userName
        .trim()
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => s[0].toUpperCase())
        .join();
    final date = review.createdAt == null
        ? ''
        : '${_month(review.createdAt!.month)} ${review.createdAt!.day}';
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.mapCard,
        border: Border.all(color: AppColors.mapPrimaryTint),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.mapPrimaryTint,
                child: Text(
                  initials.isEmpty ? 'T' : initials,
                  style: const TextStyle(
                    color: AppColors.mapText,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  review.userName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              if (date.isNotEmpty)
                Text(
                  date,
                  style: const TextStyle(
                    color: AppColors.mapSubtext,
                    fontSize: 11,
                  ),
                ),
              const SizedBox(width: 7),
              Text(
                '★ ${review.rating}',
                style: const TextStyle(
                  color: Color(0xFF805B0A),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
              if (own)
                IconButton(
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.more_horiz, size: 18),
                ),
            ],
          ),
          if (review.comment.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 7),
              child: Text(
                review.comment,
                style: const TextStyle(
                  color: AppColors.mapSubtext,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          if (review.photoUrl != null) ...[
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                review.photoUrl!,
                height: 150,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const SizedBox.shrink(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _month(int month) => const [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ][month - 1];
}
