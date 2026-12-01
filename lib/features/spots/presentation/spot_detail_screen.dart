import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import 'spot_form_screen.dart';

class SpotDetailScreen extends ConsumerStatefulWidget {
  const SpotDetailScreen({
    super.key,
    required this.spot,
    this.archived = false,
  });
  final Spot spot;
  final bool archived;

  @override
  ConsumerState<SpotDetailScreen> createState() => _SpotDetailScreenState();
}

class _SpotDetailScreenState extends ConsumerState<SpotDetailScreen> {
  bool _busy = false;

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => SpotFormScreen(spot: widget.spot)),
    );
    if (saved == true && mounted) Navigator.of(context).pop();
  }

  Future<void> _status(String status) async {
    setState(() => _busy = true);
    try {
      await ref.read(spotRepositoryProvider).setStatus(widget.spot.id, status);
      ref.invalidate(publicSpotsProvider);
      ref.invalidate(archivedSpotsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              status == 'archived' ? 'Spot archived.' : 'Spot restored.',
            ),
          ),
        );
        Navigator.of(context).pop();
      }
    } on FirebaseException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not update spot: ${error.message ?? error.code}',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update spot: $error')),
        );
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
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Spot deleted.')));
        Navigator.of(context).pop();
      }
    } on FirebaseException catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not delete spot: ${error.message ?? error.code}',
            ),
          ),
        );
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not delete spot: $error')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final spot = widget.spot;
    final isOwner = FirebaseAuth.instance.currentUser?.uid == spot.ownerId;
    return Scaffold(
      appBar: AppBar(title: const Text('Spot details')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            height: 190,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              Icons.place,
              size: 76,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            spot.name,
            style: Theme.of(context).textTheme.headlineMedium
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            '${spot.category}  •  ${spot.priceRange}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 20),
          _InfoRow(icon: Icons.schedule, title: 'Hours', value: spot.hours),
          _InfoRow(
            icon: Icons.near_me_outlined,
            title: 'Address / landmark',
            value: spot.address.isEmpty ? 'Not provided' : spot.address,
          ),
          if (spot.description.isNotEmpty)
            _InfoRow(
              icon: Icons.notes,
              title: 'About this spot',
              value: spot.description,
            ),
          if (isOwner) ...[
            const SizedBox(height: 24),
            if (widget.archived)
              FilledButton.icon(
                onPressed: _busy ? null : () => _status('active'),
                icon: const Icon(Icons.unarchive_outlined),
                label: const Text('Restore spot'),
              )
            else ...[
              FilledButton.icon(
                onPressed: _busy ? null : _edit,
                icon: const Icon(Icons.edit_outlined),
                label: const Text('Edit spot'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _status('archived'),
                icon: const Icon(Icons.archive_outlined),
                label: const Text('Archive spot'),
              ),
            ],
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _busy ? null : _delete,
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete forever'),
            ),
          ],
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(value),
            ],
          ),
        ),
      ],
    ),
  );
}
