import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

  @override
  Widget build(BuildContext context) {
    final spots = ref.watch(
      _showArchived ? archivedSpotsProvider : publicSpotsProvider,
    );
    return Scaffold(
      appBar: AppBar(
        title: Text(_showArchived ? 'Archived spots' : 'Explore spots'),
        actions: [
          TextButton(
            onPressed: () => setState(() => _showArchived = !_showArchived),
            child: Text(_showArchived ? 'Active' : 'Archived'),
          ),
        ],
      ),
      body: spots.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _MessageState(
          icon: Icons.cloud_off_outlined,
          title: 'Could not load spots',
          subtitle: 'Check your connection and try again.',
          action: TextButton(
            onPressed: () => ref.invalidate(
              _showArchived ? archivedSpotsProvider : publicSpotsProvider,
            ),
            child: const Text('Retry'),
          ),
        ),
        data: (items) => items.isEmpty
            ? _MessageState(
                icon: Icons.place_outlined,
                title: _showArchived ? 'No archived spots yet' : 'No spots yet',
                subtitle: _showArchived
                    ? 'Spots you archive will appear here.'
                    : 'Add the first hangout spot to get started.',
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) => _SpotTile(
                  spot: items[index],
                  archived: _showArchived,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => SpotDetailScreen(
                        spot: items[index],
                        archived: _showArchived,
                      ),
                    ),
                  ),
                ),
              ),
      ),
      floatingActionButton: _showArchived
          ? null
          : FloatingActionButton.extended(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => const SpotFormScreen())),
              icon: const Icon(Icons.add_location_alt_outlined),
              label: const Text('Add spot'),
            ),
    );
  }
}

class _SpotTile extends StatelessWidget {
  const _SpotTile({
    required this.spot,
    required this.archived,
    required this.onTap,
  });
  final Spot spot;
  final bool archived;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        child: Icon(_categoryIcon(spot.category)),
      ),
      title: Text(
        spot.name,
        style: const TextStyle(fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        '${spot.category}  •  ${spot.address.isEmpty ? 'Address not added' : spot.address}',
      ),
      trailing: Icon(archived ? Icons.archive_outlined : Icons.chevron_right),
    ),
  );
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 6),
          Text(subtitle, textAlign: TextAlign.center),
          if (action != null) action!,
        ],
      ),
    ),
  );
}

IconData _categoryIcon(String category) => switch (category) {
  'Cafe' => Icons.local_cafe_outlined,
  'Study Hub' => Icons.menu_book_outlined,
  'Food' => Icons.restaurant_outlined,
  'Park' => Icons.park_outlined,
  _ => Icons.place_outlined,
};
