import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});
  final Future<void> Function() onComplete;
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;
  bool _saving = false;
  static const _slides = [
    (
      Icons.map_outlined,
      'Discover public spots',
      'Find nearby cafés, study hubs, and other hangouts shared by the community.',
    ),
    (
      Icons.lock_outline,
      'Secret hideouts',
      'Save a favorite spot off the public map and share its invite link with your people.',
    ),
    (
      Icons.chat_bubble_outline,
      'Find your vibe',
      'Check in with a quick vibe update, leave a review, and help everyone find a great place to hang out.',
    ),
  ];

  Future<void> _complete() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.onComplete();
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_index];
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 18, 24, 22),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'STEP ${_index + 1} OF 3',
                    style: const TextStyle(
                      color: AppColors.mapPrimary,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving ? null : _complete,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              const Spacer(),
              Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  color: _index == 1
                      ? AppColors.mapTertiaryTint
                      : AppColors.mapPrimaryTint,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  slide.$1,
                  size: 76,
                  color: _index == 1
                      ? AppColors.mapTertiary
                      : AppColors.mapPrimary,
                ),
              ),
              const SizedBox(height: 36),
              SizedBox(
                height: 148,
                child: PageView(
                  controller: _page,
                  physics: const NeverScrollableScrollPhysics(),
                  onPageChanged: (index) => setState(() => _index = index),
                  children: [
                    for (final item in _slides)
                      Column(
                        children: [
                          Text(
                            item.$2,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.mapText,
                              fontSize: 27,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            item.$3,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: AppColors.mapSubtext,
                              height: 1.5,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const Spacer(),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index
                            ? AppColors.mapPrimary
                            : AppColors.mapPrimaryTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: FilledButton(
                  onPressed: _saving
                      ? null
                      : _index == 2
                      ? _complete
                      : () => _page.nextPage(
                          duration: const Duration(milliseconds: 250),
                          curve: Curves.easeOut,
                        ),
                  child: _saving
                      ? const SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_index == 2 ? 'Let’s go' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
