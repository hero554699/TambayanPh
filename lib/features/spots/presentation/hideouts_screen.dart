import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../core/theme/app_colors.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import 'join_hideout_screen.dart';
import 'spot_detail_screen.dart';
import 'spot_form_screen.dart';

class HideoutsScreen extends ConsumerWidget {
  const HideoutsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owned = ref.watch(ownedHideoutsProvider);
    final joined = ref.watch(joinedHideoutsProvider);
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(
        title: const Text('Hideouts'),
        actions: [
          IconButton(
            tooltip: 'Join a hideout',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const JoinHideoutScreen()),
            ),
            icon: const Icon(Icons.link),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => const SpotFormScreen(initialVisibility: 'secret'),
          ),
        ),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('Add hideout'),
        backgroundColor: AppColors.mapTertiary,
        foregroundColor: Colors.white,
      ),
      body: owned.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _MessageState(
          icon: Icons.wifi_off,
          title: 'Could not load your hideouts',
          body: 'Check your connection and try again.',
          action: TextButton(
            onPressed: () => ref.invalidate(ownedHideoutsProvider),
            child: const Text('Try again'),
          ),
        ),
        data: (ownedSpots) {
          final spots = {
            for (final spot in [...ownedSpots, ...?joined.value]) spot.id: spot,
          }.values.toList();
          return Column(
            children: [
              if (joined.hasError)
                MaterialBanner(
                  content: const Text(
                    'Could not load hideouts shared with you. Your own hideouts are still shown.',
                  ),
                  leading: const Icon(Icons.info_outline),
                  actions: [
                    TextButton(
                      onPressed: () => ref.invalidate(joinedHideoutsProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              if (joined.isLoading && joined.value == null)
                const LinearProgressIndicator(),
              Expanded(
                child: spots.isEmpty
                    ? _MessageState(
                        icon: Icons.lock_outline,
                        title: 'Your hideouts live here',
                        body: 'Join a friend’s private spot with an invite link, or create a secret hideout to share with your people.',
                        action: Column(
                          children: [
                            FilledButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const JoinHideoutScreen(),
                                ),
                              ),
                              icon: const Icon(Icons.link),
                              label: const Text('Join with invite link'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => const SpotFormScreen(
                                    initialVisibility: 'secret',
                                  ),
                                ),
                              ),
                              child: const Text('Create a hideout'),
                            ),
                          ],
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          const Text(
                            'Private spots shared with your people',
                            style: TextStyle(color: AppColors.mapSubtext),
                          ),
                          const SizedBox(height: 12),
                          for (final spot in spots) _HideoutCard(spot: spot),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HideoutCard extends StatelessWidget {
  const _HideoutCard({required this.spot});
  final Spot spot;
  @override
  Widget build(BuildContext context) {
    final isOwner = FirebaseAuth.instance.currentUser?.uid == spot.ownerId;
    final ownerName = spot.ownerName?.trim();
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: AppColors.mapTertiaryTint,
          child: Icon(Icons.lock_outline, color: AppColors.mapTertiary),
        ),
        title: Text(
          spot.name,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${spot.category} · ${spot.address.isEmpty ? 'Address not added' : spot.address}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            if (!isOwner)
              Text(
                'Shared by: ${ownerName?.isNotEmpty == true ? ownerName : 'hideout owner'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.mapSubtext,
                  fontSize: 11,
                ),
              ),
          ],
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(
          context,
        ).push(MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot))),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
  });
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(30),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 32,
            backgroundColor: AppColors.mapTertiaryTint,
            child: Icon(icon, color: AppColors.mapTertiary, size: 30),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 7),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.mapSubtext),
          ),
          if (action != null) ...[const SizedBox(height: 16), action!],
        ],
      ),
    ),
  );
}
