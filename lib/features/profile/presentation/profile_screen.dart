import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../spots/domain/spot.dart';
import '../../spots/presentation/spot_detail_screen.dart';
import '../../spots/presentation/spot_form_screen.dart';
import '../../spots/providers/spot_providers.dart';
import '../../reviews/presentation/review_form_screen.dart';
import '../../reviews/providers/review_providers.dart';
import 'settings_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final spots = ref.watch(mySpotsProvider);
    final ownedHideouts = ref.watch(ownedHideoutsProvider);
    final joinedHideouts = ref.watch(joinedHideoutsProvider);
    final reviews = ref.watch(profileReviewsProvider);
    final allSpots = spots.value ?? const <Spot>[];
    final secretSpots = {
      for (final spot in [...?ownedHideouts.value, ...?joinedHideouts.value])
        spot.id: spot,
    }.values.toList();
    final authoredReviews = reviews.value ?? const <ProfileReview>[];
    final tabs = ['My spots', 'My reviews', 'Hideouts', 'Archived'];

    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(
        title: const Text(
          'Profile',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 24),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.mapPrimaryTint),
              ),
              child: IconButton(
                tooltip: 'Settings',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                ),
                icon: const Icon(Icons.settings_outlined, size: 21),
                padding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
      body: user == null
          ? const Center(child: Text('Sign in to see your profile.'))
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: AppColors.mapPrimaryTint),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 32,
                            backgroundColor: AppColors.mapPrimaryTint,
                            backgroundImage: user.photoURL == null
                                ? null
                                : NetworkImage(user.photoURL!),
                            child: user.photoURL != null
                                ? null
                                : const Icon(
                                    Icons.person_outline,
                                    size: 34,
                                    color: AppColors.mapPrimary,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  user.displayName?.trim().isNotEmpty == true
                                      ? user.displayName!
                                      : user.email?.split('@').first ??
                                            'Tambayan member',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.mapText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                const Text(
                                  'Your TambayanPH profile',
                                  style: TextStyle(
                                    color: AppColors.mapSubtext,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 13),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 9,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.mapPrimaryTint,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _Stat(
                              label: 'Spots',
                              count: allSpots
                                  .where(
                                    (s) =>
                                        s.visibility == 'public' &&
                                        s.status == 'active',
                                  )
                                  .length,
                              loading: spots.isLoading && spots.value == null,
                              failed: spots.hasError && spots.value == null,
                            ),
                            _Stat(
                              label: 'Reviews',
                              count: authoredReviews.length,
                              loading:
                                  reviews.isLoading && reviews.value == null,
                              failed: reviews.hasError && reviews.value == null,
                            ),
                            _Stat(
                              label: 'Hideouts',
                              count: secretSpots.length,
                              loading:
                                  (ownedHideouts.isLoading &&
                                      ownedHideouts.value == null) ||
                                  (joinedHideouts.isLoading &&
                                      joinedHideouts.value == null),
                              failed:
                                  (ownedHideouts.hasError &&
                                      ownedHideouts.value == null) ||
                                  (joinedHideouts.hasError &&
                                      joinedHideouts.value == null),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: AppColors.mapPrimaryTint),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < tabs.length; i++)
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(11),
                            onTap: () => setState(() => _tab = i),
                            child: Container(
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _tab == i
                                    ? AppColors.mapPrimary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(11),
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                  ),
                                  child: Text(
                                    tabs[i],
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: _tab == i
                                          ? AppColors.mapBackground
                                          : AppColors.mapSubtext,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_tab == 0)
                  _spotTab(spots)
                else if (_tab == 1)
                  const ProfileReviewsList()
                else if (_tab == 2)
                  _hideoutsTab(ownedHideouts, joinedHideouts)
                else
                  _archivedTab(),
              ],
            ),
    );
  }

  Widget _hideoutsTab(
    AsyncValue<List<Spot>> owned,
    AsyncValue<List<Spot>> joined,
  ) {
    if (owned.isLoading && owned.value == null)
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(28),
          child: CircularProgressIndicator(),
        ),
      );
    if (owned.hasError && owned.value == null)
      return _retryState(
        'Could not load your hideouts.',
        () => ref.invalidate(ownedHideoutsProvider),
      );
    final spots = {
      for (final spot in [...?owned.value, ...?joined.value]) spot.id: spot,
    }.values.toList();
    return Column(
      children: [
        _SectionHeading(title: 'Hideouts', count: spots.length),
        if (joined.hasError)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            margin: const EdgeInsets.only(bottom: 10),
            decoration: BoxDecoration(
              color: AppColors.authErrorBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Could not load hideouts shared with you. Your own hideouts are still shown.',
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(joinedHideoutsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        if (joined.isLoading && joined.value == null)
          const LinearProgressIndicator(),
        if (spots.isEmpty)
          _empty(
            'No hideouts yet',
            'Join a hideout with an invite link, or save a secret spot.',
            Icons.lock_outline,
          )
        else ...[
          for (final spot in spots) _SpotTile(spot: spot),
        ],
      ],
    );
  }

  Widget _spotTab(AsyncValue<List<Spot>> value) {
    final spots = value.value ?? const <Spot>[];
    final public = spots
        .where((s) => s.visibility == 'public' && s.status == 'active')
        .toList();
    return _spotList(
      value,
      public,
      'No spots yet',
      'Know a good place to hang out? Share it and give your profile its first spot.',
      Icons.add_location_alt_outlined,
      action: FilledButton.icon(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const SpotFormScreen())),
        icon: const Icon(Icons.add),
        label: const Text('Add your first spot'),
      ),
    );
  }

  Future<void> _editSpot(Spot spot) async {
    final saved = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => SpotFormScreen(spot: spot)));
    if (saved == true) {
      ref.invalidate(mySpotsProvider);
      ref.invalidate(publicSpotsProvider);
    }
  }

  Future<void> _archiveSpot(Spot spot) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Archive this spot?'),
        content: Text('“${spot.name}” will move to your Archived tab.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archive'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(spotRepositoryProvider).setStatus(spot.id, 'archived');
      ref.invalidate(mySpotsProvider);
      ref.invalidate(archivedSpotsProvider);
      ref.invalidate(publicSpotsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Spot archived.')));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not archive spot. $error')),
        );
      }
    }
  }

  Widget _spotList(
    AsyncValue<List<Spot>> state,
    List<Spot> spots,
    String title,
    String body,
    IconData icon, {
    Widget? action,
  }) {
    if (state.isLoading)
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      );
    if (state.hasError)
      return _retryState(
        'Could not load this section.',
        () => ref.invalidate(mySpotsProvider),
      );
    if (spots.isEmpty) return _empty(title, body, icon, action: action);
    return Column(
      children: [
        _SectionHeading(title: 'My spots', count: spots.length),
        for (final spot in spots)
          _MySpotTile(
            spot: spot,
            onEdit: () => _editSpot(spot),
            onArchive: () => _archiveSpot(spot),
          ),
      ],
    );
  }

  Widget _archivedTab() {
    final state = ref.watch(archivedSpotsProvider);
    return state.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, __) => _retryState(
        'Could not load archived spots.',
        () => ref.invalidate(archivedSpotsProvider),
      ),
      data: (spots) => spots.isEmpty
          ? _empty(
              'No archived spots',
              'Spots you archive will be kept here.',
              Icons.archive_outlined,
            )
          : Column(
              children: [
                for (final spot in spots) _ArchivedSpotTile(spot: spot),
              ],
            ),
    );
  }

  Widget _empty(String title, String body, IconData icon, {Widget? action}) =>
      Container(
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.mapPrimaryTint),
        ),
        child: Column(
          children: [
            if (title == 'No spots yet')
              const _CommunityMascot()
            else
              Icon(icon, size: 38, color: AppColors.mapPrimary),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.mapSubtext),
            ),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      );

  Widget _retryState(String message, VoidCallback retry) => Column(
    children: [
      Text(message),
      TextButton(onPressed: retry, child: const Text('Try again')),
    ],
  );
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.count,
    this.loading = false,
    this.failed = false,
  });
  final String label;
  final int count;
  final bool loading;
  final bool failed;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        loading
            ? '…'
            : failed
            ? '—'
            : '$count',
        style: const TextStyle(
          fontWeight: FontWeight.w900,
          fontSize: 23,
          color: AppColors.mapText,
        ),
      ),
      Text(
        label,
        style: const TextStyle(
          color: AppColors.mapText,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    ],
  );
}

class _SpotTile extends StatelessWidget {
  const _SpotTile({required this.spot});
  final Spot spot;
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 9),
    color: Colors.white,
    child: ListTile(
      leading: CircleAvatar(
        backgroundColor: spot.visibility == 'secret'
            ? AppColors.mapTertiaryTint
            : AppColors.mapPrimaryTint,
        child: Icon(
          spot.visibility == 'secret'
              ? Icons.lock_outline
              : Icons.place_outlined,
          color: spot.visibility == 'secret'
              ? AppColors.mapTertiary
              : AppColors.mapPrimary,
        ),
      ),
      title: Text(
        spot.name,
        style: const TextStyle(fontWeight: FontWeight.w800),
      ),
      subtitle: Text(
        '${spot.category} · ${spot.address.isEmpty ? 'Address not added' : spot.address}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot))),
    ),
  );
}

class _ArchivedSpotTile extends ConsumerWidget {
  const _ArchivedSpotTile({required this.spot});
  final Spot spot;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Card(
    color: Colors.white,
    margin: const EdgeInsets.only(bottom: 9),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Column(
        children: [
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppColors.mapPrimaryTint,
              child: Icon(Icons.archive_outlined, color: AppColors.mapPrimary),
            ),
            title: Text(
              spot.name,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(spot.category),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () async {
                  try {
                    await ref
                        .read(spotRepositoryProvider)
                        .setStatus(spot.id, 'active');
                    ref.invalidate(archivedSpotsProvider);
                    ref.invalidate(publicSpotsProvider);
                    ref.invalidate(mySpotsProvider);
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Spot restored.')),
                      );
                  } catch (error) {
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          // freebuff fixed this
                          content: Text(
                            'Could not restore spot. ${friendlyErrorMessage(error)}',
                          ),
                        ),
                      );
                  }
                },
                icon: const Icon(Icons.unarchive_outlined),
                label: const Text('Restore'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('Delete forever?'),
                      content: Text(
                        'Delete “${spot.name}” and its reviews permanently?',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Cancel'),
                        ),
                        FilledButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.authError,
                          ),
                          child: const Text('Delete'),
                        ),
                      ],
                    ),
                  );
                  if (confirm != true) return;
                  try {
                    await ref.read(spotRepositoryProvider).delete(spot.id);
                    ref.invalidate(archivedSpotsProvider);
                    ref.invalidate(mySpotsProvider);
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Spot deleted.')),
                      );
                  } catch (error) {
                    if (context.mounted)
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          // freebuff fixed this
                          content: Text(
                            'Could not delete spot. ${friendlyErrorMessage(error)}',
                          ),
                        ),
                      );
                  }
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Delete forever'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.authError,
                ),
              ),
              const SizedBox(width: 8),
            ],
          ),
        ],
      ),
    ),
  );
}

final profileReviewsProvider = StreamProvider<List<ProfileReview>>((ref) {
  final user = ref.watch(authStateProvider).value;
  if (user == null) return Stream.value(const []);
  final spotsById = {
    for (final spot in [
      ...?ref.watch(publicSpotsProvider).value,
      ...?ref.watch(mySpotsProvider).value,
      ...?ref.watch(ownedHideoutsProvider).value,
      ...?ref.watch(joinedHideoutsProvider).value,
    ])
      spot.id: spot,
  };
  final legacySpots = spotsById.values.toList();
  return FirebaseFirestore.instance
      .collection('users')
      .doc(user.uid)
      .collection('reviews')
      .snapshots()
      .asyncMap((snapshot) async {
        final docs = <String, DocumentSnapshot<Map<String, dynamic>>>{
          for (final doc in snapshot.docs) doc.id: doc,
        };
        // Backfill reviews created before the per-user profile index existed.
        for (final spot in legacySpots) {
          if (docs.containsKey(spot.id)) continue;
          try {
            final oldReview = await FirebaseFirestore.instance
                .collection('spots')
                .doc(spot.id)
                .collection('reviews')
                .doc(user.uid)
                .get();
            if (!oldReview.exists) continue;
            final data = oldReview.data()!;
            final indexRef = FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .collection('reviews')
                .doc(spot.id);
            await indexRef.set({
              'spotId': spot.id,
              'spotName': spot.name,
              'userName': data['userName'],
              'rating': data['rating'],
              'comment': data['comment'],
              'updatedAt': data['updatedAt'] ?? FieldValue.serverTimestamp(),
              'createdAt': data['createdAt'] ?? FieldValue.serverTimestamp(),
            }, SetOptions(merge: true));
            docs[spot.id] = await indexRef.get();
          } on FirebaseException catch (error) {
            if (error.code != 'permission-denied' && error.code != 'not-found')
              rethrow;
          }
        }
        final values = <ProfileReview>[];
        for (final doc in docs.values) {
          final data = doc.data() ?? const <String, dynamic>{};
          var spot = spotsById[doc.id];
          if (spot == null) {
            try {
              final spotDoc = await FirebaseFirestore.instance
                  .collection('spots')
                  .doc(doc.id)
                  .get();
              if (spotDoc.exists) spot = Spot.fromDoc(spotDoc);
            } on FirebaseException catch (error) {
              if (error.code != 'permission-denied' &&
                  error.code != 'not-found')
                rethrow;
            }
          }
          values.add(
            ProfileReview(
              spotId: doc.id,
              spotName: spot?.name ?? data['spotName'] as String? ?? 'Spot',
              rating: (data['rating'] as num?)?.toInt() ?? 0,
              comment: data['comment'] as String? ?? '',
              spot: spot,
            ),
          );
        }
        values.sort((a, b) => a.spotName.compareTo(b.spotName));
        return values;
      });
});

class ProfileReview {
  const ProfileReview({
    required this.spotId,
    required this.spotName,
    required this.rating,
    required this.comment,
    this.spot,
  });
  final String spotId;
  final String spotName;
  final int rating;
  final String comment;
  final Spot? spot;
}

class ProfileReviewsList extends ConsumerWidget {
  const ProfileReviewsList({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviews = ref.watch(profileReviewsProvider);
    return reviews.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(30),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (_, __) => Center(
        child: Column(
          children: [
            const Text('Could not load your reviews.'),
            TextButton(
              onPressed: () => ref.invalidate(profileReviewsProvider),
              child: const Text('Try again'),
            ),
          ],
        ),
      ),
      data: (items) => items.isEmpty
          ? Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.mapPrimaryTint),
              ),
              child: const Column(
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 38,
                    color: AppColors.mapPrimary,
                  ),
                  SizedBox(height: 10),
                  Text(
                    'No reviews yet',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
                  ),
                  SizedBox(height: 5),
                  Text(
                    'Reviews you write will show up here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.mapSubtext),
                  ),
                ],
              ),
            )
          : Column(
              children: [
                _SectionHeading(title: 'My reviews', count: items.length),
                for (final review in items) _ProfileReviewTile(review: review),
              ],
            ),
    );
  }
}

class _ProfileReviewTile extends ConsumerWidget {
  const _ProfileReviewTile({required this.review});
  final ProfileReview review;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete review?'),
        content: Text('Delete your review of “${review.spotName}”?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.authErrorBackground,
              foregroundColor: AppColors.authErrorText,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(reviewRepositoryProvider).delete(review.spotId);
      ref.invalidate(profileReviewsProvider);
      ref.invalidate(spotReviewsProvider(review.spotId));
      ref.invalidate(mySpotReviewProvider(review.spotId));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete review. $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: AppColors.mapPrimaryTint),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _SpotThumbnail(spot: review.spot, size: 42),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    review.spotName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    '★ ${review.rating} out of 5',
                    style: const TextStyle(
                      color: Color(0xFF8D5B00),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (review.comment.trim().isNotEmpty) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              review.comment,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.mapSubtext, fontSize: 13),
            ),
          ),
        ],
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: review.spot == null
                      ? null
                      : () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ReviewFormScreen(spot: review.spot!),
                          ),
                        ),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mapPrimaryTint,
                    foregroundColor: AppColors.mapText,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Edit'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: () => _delete(context, ref),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.authErrorBackground,
                    foregroundColor: AppColors.authErrorText,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.count});
  final String title;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: AppColors.mapText,
            ),
          ),
        ),
        Text(
          '$count ${_countLabel(title, count)}',
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: AppColors.mapSubtext,
          ),
        ),
      ],
    ),
  );
}

String _countLabel(String title, int count) {
  final label = switch (title) {
    'My spots' => 'spot',
    'My reviews' => 'review',
    'Hideouts' => 'hideout',
    _ => 'item',
  };
  return '$label${count == 1 ? '' : 's'}';
}

class _CommunityMascot extends StatelessWidget {
  const _CommunityMascot();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 195,
    height: 147,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 154,
          height: 143,
          decoration: const BoxDecoration(
            color: AppColors.mapPrimaryTint,
            shape: BoxShape.circle,
          ),
        ),
        Positioned(
          top: 9,
          left: 5,
          child: Transform.rotate(
            angle: -.12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.mapSecondary,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Text(
                'Hello!',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
        Positioned(
          top: 50,
          left: 62,
          child: Transform.rotate(
            angle: .1,
            child: Container(
              width: 91,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.mapPrimary,
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.sentiment_satisfied_alt,
                color: Colors.white,
                size: 42,
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 21,
          child: Transform.rotate(
            angle: -.1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.mapTertiaryTint,
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Text(
                'Tara!',
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ),
        ),
        const Positioned(
          right: 10,
          top: 27,
          child: Icon(
            Icons.auto_awesome,
            color: AppColors.mapPrimary,
            size: 22,
          ),
        ),
        const Positioned(
          right: 16,
          bottom: 19,
          child: Icon(Icons.circle, color: AppColors.mapSecondary, size: 6),
        ),
      ],
    ),
  );
}

class _MySpotTile extends StatelessWidget {
  const _MySpotTile({
    required this.spot,
    required this.onEdit,
    required this.onArchive,
  });
  final Spot spot;
  final VoidCallback onEdit;
  final VoidCallback onArchive;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: AppColors.mapPrimaryTint),
    ),
    child: Column(
      children: [
        Row(
          children: [
            _SpotThumbnail(spot: spot, size: 58),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    spot.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    spot.category,
                    style: const TextStyle(
                      color: AppColors.mapSubtext,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.mapSubtext),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 44,
                child: FilledButton(
                  onPressed: onEdit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.mapPrimaryTint,
                    foregroundColor: AppColors.mapText,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Edit'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: SizedBox(
                height: 44,
                child: OutlinedButton(
                  onPressed: onArchive,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.mapText,
                    side: const BorderSide(color: AppColors.mapPrimaryTint),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: const Text('Archive'),
                ),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SpotThumbnail extends StatelessWidget {
  const _SpotThumbnail({required this.spot, required this.size});
  final Spot? spot;
  final double size;

  @override
  Widget build(BuildContext context) {
    final imageUrl = spot?.photoUrls.isNotEmpty == true
        ? spot!.photoUrls.first
        : null;
    final color = spot?.visibility == 'secret'
        ? AppColors.mapTertiaryTint
        : AppColors.mapSecondaryTint;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size,
        height: size,
        child: imageUrl == null
            ? Container(
                color: color,
                child: Icon(
                  spot?.visibility == 'secret'
                      ? Icons.lock_outline
                      : Icons.local_cafe_outlined,
                  color: spot?.visibility == 'secret'
                      ? AppColors.mapTertiary
                      : AppColors.mapText,
                  size: size * .46,
                ),
              )
            : Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: color,
                  child: const Icon(Icons.image_not_supported_outlined),
                ),
              ),
      ),
    );
  }
}
