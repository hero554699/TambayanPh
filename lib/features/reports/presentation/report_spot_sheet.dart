import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../spots/domain/spot.dart';
import '../providers/report_providers.dart';

const _reasons = [
  'Fake or spam',
  'Inappropriate',
  'Wrong location',
  'Something else',
];

class ReportSpotSheet extends ConsumerStatefulWidget {
  const ReportSpotSheet({super.key, required this.spot});

  final Spot spot;

  @override
  ConsumerState<ReportSpotSheet> createState() => _ReportSpotSheetState();
}

class _ReportSpotSheetState extends ConsumerState<ReportSpotSheet> {
  final _details = TextEditingController();
  String? _reason;
  bool _submitting = false;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_reason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Choose a reason for your report.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      await ref
          .read(spotReportRepositoryProvider)
          .submit(
            spotId: widget.spot.id,
            reason: _reason!,
            details: _details.text,
          );
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            // freebuff fixed this
            content: Text(
              'Could not send report. ${friendlyErrorMessage(error)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        8,
        20,
        18 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Report spot',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900),
                  ),
                ),
                IconButton(
                  onPressed: _submitting ? null : () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              widget.spot.name,
              style: const TextStyle(color: AppColors.mapSubtext),
            ),
            const SizedBox(height: 18),
            const Text(
              'Why are you reporting this spot?',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final reason in _reasons)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: InkWell(
                  onTap: _submitting
                      ? null
                      : () => setState(() => _reason = reason),
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 11),
                    decoration: BoxDecoration(
                      color: _reason == reason
                          ? AppColors.mapPrimaryTint
                          : AppColors.mapCard,
                      border: Border.all(
                        color: _reason == reason
                            ? AppColors.mapPrimary
                            : AppColors.mapPrimaryTint,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          _reason == reason
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          size: 18,
                          color: _reason == reason
                              ? AppColors.mapPrimary
                              : AppColors.mapSubtext,
                        ),
                        const SizedBox(width: 9),
                        Text(
                          reason,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 5),
            TextField(
              controller: _details,
              enabled: !_submitting,
              maxLength: 300,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Add context to your report (optional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Submit report'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showReportSentSheet(BuildContext context, String spotName) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.mapBackground,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.mapPrimaryTint,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Icon(Icons.check, color: AppColors.mapPrimary, size: 28),
              ),
              const SizedBox(height: 14),
              const Text(
                'Report sent',
                style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 8),
              Text(
                'Thanks for letting us know about $spotName.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.mapSubtext),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
