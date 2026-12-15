import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import 'spot_detail_screen.dart';
import 'spot_form_screen.dart';

class SpotsListScreen extends ConsumerStatefulWidget {
  const SpotsListScreen({super.key, this.showArchivedInitially = false});

  final bool showArchivedInitially;

  @override
  ConsumerState<SpotsListScreen> createState() => _SpotsListScreenState();
}

class _SpotsListScreenState extends ConsumerState<SpotsListScreen> {
  late bool _showArchived = widget.showArchivedInitially;
  final Set<String> _busyIds = {};

  Future<void> _changeStatus(Spot spot, String status) async {
    setState(() => _busyIds.add(spot.id));
    try {
      await ref.read(spotRepositoryProvider).setStatus(spot.id, status);
      ref.invalidate(publicSpotsProvider);
      ref.invalidate(archivedSpotsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'active' ? 'Spot restored.' : 'Spot archived.',
            ),
          ),
        );
      }
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        _message('Could not update spot. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _busyIds.remove(spot.id));
    }
  }

  Future<void> _deleteForever(Spot spot) async {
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
                backgroundColor: Color(0xFFF9DCD5),
                child: Icon(
                  Icons.delete_outline,
                  color: AppColors.vibePackedText,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Delete this spot forever?',
                style: TextStyle(
                  color: AppColors.vibePackedText,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                spot.name,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              const Text(
                'Its reviews, photos and ratings will be permanently removed. This cannot be undone.',
              ),
              const SizedBox(height: 8),
              const Text(
                "Unlike archiving, you can't restore it later.",
                style: TextStyle(color: AppColors.vibePackedText, fontSize: 12),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.vibePackedText,
                  ),
                  child: const Text('Delete forever'),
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
    if (confirmed != true || !mounted) return;
    setState(() => _busyIds.add(spot.id));
    try {
      await ref.read(spotRepositoryProvider).delete(spot.id);
      ref.invalidate(archivedSpotsProvider);
      ref.invalidate(publicSpotsProvider);
      if (mounted) _message('Spot deleted forever.');
    } catch (error) {
      // freebuff fixed this
      if (mounted)
        _message('Could not delete spot. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _busyIds.remove(spot.id));
    }
  }

  void _message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    final archived = _showArchived;
    final spots = ref.watch(
      archived ? archivedSpotsProvider : publicSpotsProvider,
    );
    if (!archived) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Explore spots'),
          actions: [
            TextButton(
              onPressed: () => setState(() => _showArchived = true),
              child: const Text('Archived'),
            ),
          ],
        ),
        body: spots.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) =>
              _ErrorState(onRetry: () => ref.invalidate(publicSpotsProvider)),
          data: (items) => items.isEmpty
              ? const _EmptyState(
                  title: 'No spots yet',
                  subtitle: 'Add the first hangout spot to get started.',
                  icon: Icons.place_outlined,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _PublicSpotTile(
                    spot: items[index],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => SpotDetailScreen(spot: items[index]),
                      ),
                    ),
                  ),
                ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SpotFormScreen())),
          icon: const Icon(Icons.add_location_alt_outlined),
          label: const Text('Add spot'),
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 18),
              child: Row(
                children: [
                  _BackButton(onTap: () => Navigator.of(context).pop()),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Archived spots',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w900,
                            color: AppColors.mapText,
                          ),
                        ),
                        Text(
                          'Profile · Manage your spots',
                          style: TextStyle(
                            color: AppColors.mapSubtext,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.mapPrimaryTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.archive_outlined, color: AppColors.mapPrimary),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Archived, not deleted.',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Hidden from map and search. Your reviews and photos are kept. Restore anytime.',
                            style: TextStyle(
                              color: AppColors.mapSubtext,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: spots.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => _ErrorState(
                  onRetry: () => ref.invalidate(archivedSpotsProvider),
                ),
                data: (items) => items.isEmpty
                    ? const _EmptyState(
                        title: 'No archived spots',
                        subtitle: "All clear! Archived spots stay here until you're ready to restore them.",
                        icon: Icons.inventory_2_outlined,
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                            child: Row(
                              children: [
                                const Expanded(
                                  child: Text(
                                    'Your archived spots',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${items.length} ${items.length == 1 ? 'spot' : 'spots'}',
                                  style: const TextStyle(
                                    color: AppColors.mapSubtext,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Expanded(
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                              itemCount: items.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 10),
                              itemBuilder: (context, index) {
                                final spot = items[index];
                                return _ArchivedSpotCard(
                                  spot: spot,
                                  busy: _busyIds.contains(spot.id),
                                  onRestore: () =>
                                      _changeStatus(spot, 'active'),
                                  onDelete: () => _deleteForever(spot),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArchivedSpotCard extends StatelessWidget {
  const _ArchivedSpotCard({
    required this.spot,
    required this.busy,
    required this.onRestore,
    required this.onDelete,
  });
  final Spot spot;
  final bool busy;
  final VoidCallback onRestore;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(13),
    decoration: BoxDecoration(
      color: AppColors.mapCard,
      border: Border.all(
        color: spot.visibility == 'secret'
            ? const Color(0xFFE6DDF7)
            : AppColors.mapPrimaryTint,
      ),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (spot.photoUrls.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.network(
                  spot.photoUrls.first,
                  width: 54,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      _SpotIcon(secret: spot.visibility == 'secret'),
                ),
              )
            else
              _SpotIcon(secret: spot.visibility == 'secret'),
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
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    spot.visibility == 'secret'
                        ? 'Secret hideout · You own this'
                        : '${spot.category} · You own this',
                    style: const TextStyle(
                      color: AppColors.mapSubtext,
                      fontSize: 11,
                    ),
                  ),
                  Text(
                    'Archived',
                    style: const TextStyle(
                      color: AppColors.mapSubtext,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            if (busy)
              const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        if (spot.visibility == 'secret')
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'Restore keeps it invite-link only. Never public.',
              style: TextStyle(color: Color(0xFF7359B8), fontSize: 11),
            ),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: busy ? null : onRestore,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mapPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text('Restore'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextButton(
                onPressed: busy ? null : onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.vibePackedText,
                ),
                child: const Text('Delete forever'),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class _SpotIcon extends StatelessWidget {
  const _SpotIcon({required this.secret});
  final bool secret;
  @override
  Widget build(BuildContext context) => Container(
    width: 54,
    height: 54,
    decoration: BoxDecoration(
      color: secret ? const Color(0xFFECE5F7) : AppColors.mapPrimaryTint,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Icon(
      secret ? Icons.lock_outline : Icons.local_cafe_outlined,
      color: secret ? const Color(0xFF7359B8) : AppColors.mapPrimary,
    ),
  );
}

class _PublicSpotTile extends StatelessWidget {
  const _PublicSpotTile({required this.spot, required this.onTap});
  final Spot spot;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(child: Icon(_categoryIcon(spot.category))),
      title: Text(
        spot.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${spot.category} • ${spot.address.isEmpty ? 'Address not added' : spot.address}',
      ),
      trailing: const Icon(Icons.chevron_right),
    ),
  );
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 44,
    height: 44,
    child: OutlinedButton(
      onPressed: onTap,
      style: OutlinedButton.styleFrom(
        padding: EdgeInsets.zero,
        side: const BorderSide(color: AppColors.mapPrimaryTint),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: const Icon(Icons.arrow_back, size: 19),
    ),
  );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.icon,
  });
  final String title;
  final String subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 104,
            height: 104,
            decoration: BoxDecoration(
              color: AppColors.mapSecondaryTint,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Icon(icon, size: 40, color: AppColors.mapPrimary),
          ),
          const SizedBox(height: 20),
          Text(
            title,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w900,
              color: AppColors.mapText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mapSubtext, height: 1.4),
          ),
        ],
      ),
    ),
  );
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Could not load spots. Check your connection.'),
        TextButton(onPressed: onRetry, child: const Text('Retry')),
      ],
    ),
  );
}

IconData _categoryIcon(String category) => switch (category) {
  'Cafe' || 'Kanto Eats' => Icons.local_cafe_outlined,
  'Study Hub' => Icons.menu_book_outlined,
  'Food' => Icons.restaurant_outlined,
  'Park' => Icons.park_outlined,
  _ => Icons.place_outlined,
};
