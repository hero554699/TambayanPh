import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

const termsVersion = '1.0.0';

class TermsAndConditionsScreen extends StatefulWidget {
  const TermsAndConditionsScreen({
    super.key,
    this.requiresAcceptance = false,
    this.acceptedAt,
    this.onAccept,
  });

  final bool requiresAcceptance;
  final DateTime? acceptedAt;
  final Future<void> Function()? onAccept;

  @override
  State<TermsAndConditionsScreen> createState() =>
      _TermsAndConditionsScreenState();
}

class _TermsAndConditionsScreenState extends State<TermsAndConditionsScreen> {
  bool _agreed = false;
  bool _saving = false;

  Future<void> _accept() async {
    if (!_agreed || widget.onAccept == null || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.onAccept!();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not save your acceptance. $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(
      automaticallyImplyLeading: !widget.requiresAcceptance,
      title: Text(
        widget.requiresAcceptance ? 'Terms and conditions' : 'Terms',
        style: const TextStyle(fontWeight: FontWeight.w900),
      ),
    ),
    body: Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: AppColors.mapPrimaryTint),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: AppColors.mapPrimaryTint,
                      child: Icon(
                        Icons.description_outlined,
                        color: AppColors.mapPrimary,
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'A few things before you explore',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 17,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Please read how TambayanPH handles spots, reviews, and shared hideouts.',
                            style: TextStyle(
                              color: AppColors.mapSubtext,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!widget.requiresAcceptance && widget.acceptedAt != null) ...[
                const SizedBox(height: 10),
                Text(
                  'Accepted on ${_date(widget.acceptedAt!)} · Version $termsVersion',
                  style: const TextStyle(
                    color: AppColors.mapSubtext,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              const _TermsSection(
                title: '1. Use TambayanPH respectfully',
                body: 'Use the app to discover and share places responsibly. Do not post illegal, harmful, misleading, or abusive content, and do not use the app to harass or endanger anyone.',
              ),
              const _TermsSection(
                title: '2. Spot information and photos',
                body: 'Only share information and photos you have the right to use. Keep names, categories, addresses, opening hours, and other details accurate. You remain responsible for the content you post.',
              ),
              const _TermsSection(
                title: '3. Public spots and secret hideouts',
                body: 'Public spots can be discovered by other signed-in users. Secret hideouts are limited to the owner and people who join with an invite. Anyone with a valid invite link may be able to join, so share it only with people you trust.',
              ),
              const _TermsSection(
                title: '4. Reviews and community reports',
                body: 'Reviews should reflect your own visit and follow community guidelines. You can edit or delete your review. TambayanPH may review reports and remove content that violates these terms.',
              ),
              const _TermsSection(
                title: '5. Location and real-world visits',
                body: 'Location access is optional and is used to help show distance and nearby spots. Check a place’s current details before visiting, use your own judgment, and respect the venue and people there.',
              ),
              const _TermsSection(
                title: '6. Your account',
                body: 'Keep access to your account secure and use your own account when posting. Your spots, reviews, and hideout membership are associated with the account that created or joined them.',
              ),
              const _TermsSection(
                title: '7. Changes and availability',
                body: 'Features may change as the project improves. The app and user-submitted information are provided as-is; availability and accuracy are not guaranteed.',
              ),
              const SizedBox(height: 8),
              const Text(
                'Questions? Use the Help section in Settings.',
                style: TextStyle(color: AppColors.mapSubtext, height: 1.4),
              ),
            ],
          ),
        ),
        if (widget.requiresAcceptance)
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              decoration: const BoxDecoration(
                color: AppColors.mapBackground,
                border: Border(
                  top: BorderSide(color: AppColors.mapPrimaryTint),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CheckboxListTile(
                    value: _agreed,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() => _agreed = value == true),
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text(
                      'I have read and agree to the Terms and Conditions.',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    activeColor: AppColors.mapPrimary,
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _agreed && !_saving ? _accept : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.mapPrimary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: _saving
                          ? const SizedBox.square(
                              dimension: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Agree and continue'),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

class PrivacyNoticeScreen extends StatelessWidget {
  const PrivacyNoticeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(title: const Text('Privacy Notice')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: const [
        _TermsSection(
          title: 'Information in your account',
          body: 'TambayanPH uses your Firebase account to associate your profile, spots, reviews, and hideout membership with you.',
        ),
        _TermsSection(
          title: 'Location',
          body: 'Location permission is optional. When granted, the app uses your device location to show nearby spots and distances. You can deny or revoke this permission in device settings.',
        ),
        _TermsSection(
          title: 'Photos and spot content',
          body: 'Photos you choose to upload are stored by the app’s image hosting service and their links are saved with the relevant spot or review.',
        ),
        _TermsSection(
          title: 'Visibility and control',
          body: 'Public spot details and reviews are visible to signed-in users. Secret hideouts are restricted to their owners and joined members. You can edit or delete content you have posted from your Profile.',
        ),
      ],
    ),
  );
}

class _TermsSection extends StatelessWidget {
  const _TermsSection({required this.title, required this.body});
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 17),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: AppColors.mapText,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          body,
          style: const TextStyle(
            color: AppColors.mapSubtext,
            fontSize: 14,
            height: 1.45,
          ),
        ),
      ],
    ),
  );
}

String _date(DateTime date) => '${date.month}/${date.day}/${date.year}';
