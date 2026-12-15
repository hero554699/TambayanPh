import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../domain/spot.dart';
import '../providers/spot_providers.dart';
import 'spot_form_screen.dart';

class SpotSuccessScreen extends StatelessWidget {
  const SpotSuccessScreen({super.key, required this.spot});
  final Spot spot;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    body: spot.visibility == 'secret'
        ? _SecretSuccessBody(spot: spot)
        : SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(spot),
                          style: OutlinedButton.styleFrom(
                            padding: EdgeInsets.zero,
                            side: const BorderSide(
                              color: AppColors.mapPrimaryTint,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: const Icon(Icons.arrow_back),
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Text(
                        'Spot shared!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                          color: AppColors.mapText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),
                  const _SuccessIllustration(),
                  const SizedBox(height: 22),
                  const Row(
                    children: [
                      Icon(
                        Icons.check_circle_outline,
                        color: Color(0xFF28684D),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'YOUR SPOT IS ON THE MAP!',
                        style: TextStyle(
                          color: Color(0xFF28684D),
                          fontWeight: FontWeight.w900,
                          fontSize: 12,
                          letterSpacing: .7,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Thanks! Your spot is on the map.',
                    style: TextStyle(
                      fontSize: 29,
                      fontWeight: FontWeight.w900,
                      height: 1.08,
                      color: AppColors.mapText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'More places, more connections. Thanks for sharing your favorite spot.',
                    style: TextStyle(color: AppColors.mapSubtext, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.mapCard,
                      border: Border.all(color: AppColors.mapPrimaryTint),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.local_cafe_outlined,
                          color: AppColors.mapPrimary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                spot.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '${_displayCategory(spot)} · ${spot.address.isEmpty ? 'Address not added' : spot.address}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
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
                  const Spacer(),
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: FilledButton.icon(
                      onPressed: () => Navigator.of(context).pop(spot),
                      icon: const Icon(Icons.arrow_forward),
                      label: const Text('View on map'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pushReplacement(
                        MaterialPageRoute(
                          builder: (_) => const SpotFormScreen(),
                        ),
                      ),
                      child: const Text('Add another'),
                    ),
                  ),
                ],
              ),
            ),
          ),
  );
}

String _displayCategory(Spot spot) {
  if (spot.tags.contains('Live music')) return 'Live music';
  if (spot.tags.contains('Scenic views')) return 'Scenic view';
  if (spot.category == 'Cafe' || spot.category == 'Food') return 'Kanto Eats';
  return spot.category;
}

class _SecretSuccessBody extends ConsumerStatefulWidget {
  const _SecretSuccessBody({required this.spot});
  final Spot spot;

  @override
  ConsumerState<_SecretSuccessBody> createState() => _SecretSuccessBodyState();
}

class _SecretSuccessBodyState extends ConsumerState<_SecretSuccessBody> {
  late Spot _spot = widget.spot;
  bool _busy = false;

  String get _inviteLink => Uri(
    scheme: 'tambayan',
    host: 'invite',
    path: '/${_spot.id}',
    queryParameters: {'token': _spot.inviteToken ?? ''},
  ).toString();

  Future<void> _copyLink() async {
    await Clipboard.setData(ClipboardData(text: _inviteLink));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Invite link copied. Share it with a friend.'),
        ),
      );
    }
  }

  Future<void> _regenerate() async {
    setState(() => _busy = true);
    try {
      final token = await ref
          .read(spotRepositoryProvider)
          .regenerateInvite(_spot.id);
      if (mounted) setState(() => _spot = _spot.copyWith(inviteToken: token));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          // freebuff fixed this
          SnackBar(
            content: Text(
              'Could not regenerate invite. ${friendlyErrorMessage(error)}',
            ),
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
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(widget.spot),
                  style: OutlinedButton.styleFrom(
                    padding: EdgeInsets.zero,
                    side: const BorderSide(color: AppColors.mapPrimaryTint),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Icon(Icons.arrow_back),
                ),
              ),
              const SizedBox(width: 12),
              const Text(
                'Hideout saved!',
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                  color: AppColors.mapText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 26),
          const _SuccessIllustration(),
          const SizedBox(height: 14),
          const Row(
            children: [
              Icon(Icons.lock_outline, color: Color(0xFF7359B8), size: 18),
              SizedBox(width: 8),
              Text(
                'YOUR SECRET IS SAFE!',
                style: TextStyle(
                  color: Color(0xFF7359B8),
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: .7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Your hideout is ready',
            style: TextStyle(
              fontSize: 29,
              fontWeight: FontWeight.w900,
              height: 1.08,
              color: AppColors.mapText,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Only people with this invite link can see this spot.',
            style: TextStyle(color: Color(0xFF7359B8), height: 1.4),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Your invite link',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
              TextButton(
                onPressed: _busy ? null : _regenerate,
                child: const Text('Regenerate link'),
              ),
            ],
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.mapCard,
              border: Border.all(color: AppColors.mapPrimaryTint),
              borderRadius: BorderRadius.circular(16),
            ),
            child: SelectableText(
              _inviteLink,
              style: const TextStyle(fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            // freebuff fixed this
            'Anyone with this link can join. Friends can paste it on the Hideouts tab: tap the link icon, then Join a hideout.',
            style: TextStyle(
              color: AppColors.mapSubtext,
              fontSize: 11,
              height: 1.4,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              onPressed: _busy ? null : _copyLink,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFF7359B8),
              ),
              // freebuff fixed this
              child: const Text('Copy invite link'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).pop(widget.spot),
              child: const Text('Done'),
            ),
          ),
        ],
      ),
    ),
  );
}

class _SuccessIllustration extends StatelessWidget {
  const _SuccessIllustration();
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 228,
    child: Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: 214,
          height: 214,
          decoration: const BoxDecoration(
            color: AppColors.mapPrimaryTint,
            shape: BoxShape.circle,
          ),
        ),
        Transform.rotate(
          angle: .12,
          child: Container(
            width: 152,
            height: 122,
            decoration: BoxDecoration(
              color: AppColors.mapPrimary,
              borderRadius: BorderRadius.circular(30),
            ),
            child: const Center(
              child: Text(
                '☺',
                style: TextStyle(fontSize: 78, color: Colors.white, height: 1),
              ),
            ),
          ),
        ),
        Positioned(
          left: 10,
          top: 28,
          child: Transform.rotate(
            angle: -.12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF8B77F),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Text(
                'Hello!',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: AppColors.mapText,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 8,
          bottom: 42,
          child: Transform.rotate(
            angle: -.08,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
              decoration: BoxDecoration(
                color: const Color(0xFFEAE3F5),
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Text(
                'Tara!',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                  color: AppColors.mapText,
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          right: 22,
          top: 54,
          child: Icon(
            Icons.auto_awesome,
            color: AppColors.mapPrimary,
            size: 34,
          ),
        ),
        const Positioned(
          right: 32,
          bottom: 52,
          child: Icon(Icons.circle, color: Color(0xFFF8B77F), size: 12),
        ),
      ],
    ),
  );
}
