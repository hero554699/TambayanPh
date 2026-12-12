import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../providers/spot_providers.dart';
import 'spot_detail_screen.dart';

class JoinHideoutScreen extends ConsumerStatefulWidget {
  const JoinHideoutScreen({super.key});

  @override
  ConsumerState<JoinHideoutScreen> createState() => _JoinHideoutScreenState();
}

class _JoinHideoutScreenState extends ConsumerState<JoinHideoutScreen> {
  final _link = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _link.dispose();
    super.dispose();
  }

  (String, String)? _parseInvite(String value) {
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'tambayan' ||
        uri.host != 'invite' ||
        uri.pathSegments.length != 1) {
      return null;
    }
    final token = uri.queryParameters['token'];
    if (token == null || token.isEmpty) return null;
    return (uri.pathSegments.single, token);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null && mounted)
      setState(() => _link.text = data!.text!.trim());
  }

  Future<void> _join() async {
    final invite = _parseInvite(_link.text);
    if (invite == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Paste a valid Tambayan hideout invite link.'),
        ),
      );
      return;
    }
    setState(() => _busy = true);
    try {
      final spot = await ref
          .read(spotRepositoryProvider)
          .acceptInvite(spotId: invite.$1, token: invite.$2);
      ref.invalidate(publicSpotsProvider);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot)),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not join hideout: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(title: const Text('Join a hideout')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.mapTertiaryTint,
            borderRadius: BorderRadius.circular(18),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.lock_outline, color: Color(0xFF7359B8)),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Hideouts are private. Paste the invite link someone shared with you to join.',
                  style: TextStyle(height: 1.4),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text(
          'Invite link',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _link,
          minLines: 2,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Paste your hideout link',
          ),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: _paste,
            icon: const Icon(Icons.content_paste, size: 17),
            label: const Text('Paste link'),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: _busy ? null : _join,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.lock_open_outlined),
            label: const Text('Join hideout'),
          ),
        ),
      ],
    ),
  );
}
