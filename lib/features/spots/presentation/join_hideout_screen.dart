import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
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
  String? _error;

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
      setState(() {
        _link.text = data!.text!.trim();
        // freebuff fixed this
        _error = null;
      });
  }

  Future<void> _join() async {
    final invite = _parseInvite(_link.text);
    if (invite == null) {
      setState(
        () => _error =
            'This invite link is invalid. Ask the owner for a new one.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final spot = await ref
          .read(spotRepositoryProvider)
          .acceptInvite(spotId: invite.$1, token: invite.$2);
      ref.invalidate(joinedHideoutsProvider);
      ref.invalidate(ownedHideoutsProvider);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => SpotDetailScreen(spot: spot)),
      );
    } catch (error) {
      if (mounted)
        setState(
          // freebuff fixed this
          () => _error = friendlyErrorMessage(
            error,
            fallback: 'This invite link is invalid or expired. Ask the owner to share a fresh link.',
          ),
        );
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
          maxLines: 1,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.done,
          // freebuff fixed this
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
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
        if (_error != null)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.authErrorBackground,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, color: AppColors.authError),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    _error!,
                    style: const TextStyle(color: AppColors.authErrorText),
                  ),
                ),
              ],
            ),
          ),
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
