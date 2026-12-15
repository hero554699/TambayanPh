import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../map/presentation/map_screen.dart';
import '../../spots/presentation/hideouts_screen.dart';
import 'profile_screen.dart';
import 'onboarding_screen.dart';
import 'legal_documents_screen.dart';
import '../providers/settings_providers.dart';
import '../../spots/providers/spot_providers.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell> {
  int _selectedIndex = 0;
  bool? _termsAccepted;
  bool? _onboardingComplete;
  bool _setupError = false;
  static const _screens = [MapScreen(), HideoutsScreen(), ProfileScreen()];

  @override
  void initState() {
    super.initState();
    _loadAccountSetup();
  }

  Future<void> _loadAccountSetup() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      // Repair old spots that were saved without their owner's display name.
      // This only queries and updates spots owned by this signed-in account.
      try {
        await ref.read(spotRepositoryProvider).backfillMyOwnerNames();
      } catch (_) {
        // The app can still open if legacy owner-name repair is temporarily unavailable.
      }
      if (mounted) {
        setState(() {
          final data = doc.data();
          _termsAccepted = data?['termsVersion'] == termsVersion;
          _onboardingComplete = data?['onboardingComplete'] == true;
          _setupError = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _setupError = true);
    }
  }

  Future<void> _acceptTerms() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw StateError('Sign in to continue.');
    await FirebaseFirestore.instance.collection('users').doc(uid).set({
      'termsVersion': termsVersion,
      'termsAcceptedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    if (mounted) setState(() => _termsAccepted = true);
  }

  Future<void> _finishOnboarding() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      if (uid != null)
        await FirebaseFirestore.instance.collection('users').doc(uid).set({
          'onboardingComplete': true,
        }, SetOptions(merge: true));
    } catch (_) {}
    if (mounted) setState(() => _onboardingComplete = true);
  }

  @override
  Widget build(BuildContext context) {
    if (_setupError) {
      return Scaffold(
        backgroundColor: AppColors.mapBackground,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off,
                  size: 42,
                  color: AppColors.mapPrimary,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Could not load your account setup.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
                TextButton(
                  onPressed: _loadAccountSetup,
                  child: const Text('Try again'),
                ),
              ],
            ),
          ),
        ),
      );
    }
    if (_termsAccepted == null || _onboardingComplete == null) {
      return const Scaffold(
        backgroundColor: AppColors.mapBackground,
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (!_termsAccepted!) {
      return TermsAndConditionsScreen(
        requiresAcceptance: true,
        onAccept: _acceptTerms,
      );
    }
    if (_onboardingComplete == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_onboardingComplete == false)
      return OnboardingScreen(onComplete: _finishOnboarding);
    final themePreference =
        ref.watch(nightThemePreferenceProvider).value ?? 'Auto';
    final hour = DateTime.now().hour;
    final night =
        themePreference == 'On' ||
        (themePreference == 'Auto' && (hour >= 18 || hour < 5));
    return Scaffold(
      body: IndexedStack(index: _selectedIndex, children: _screens),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        backgroundColor: night
            ? AppColors.nightMapBackground
            : AppColors.mapBackground,
        indicatorColor: night
            ? AppColors.nightMapSurface
            : AppColors.mapPrimaryTint,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            color: states.contains(WidgetState.selected)
                ? (night ? Colors.white : AppColors.mapPrimary)
                : night
                ? Colors.white70
                : AppColors.mapSubtext,
          ),
        ),
        destinations: [
          NavigationDestination(
            icon: Icon(
              Icons.map_outlined,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(Icons.map, color: AppColors.mapPrimary),
            label: 'Map',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.lock_outline,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(Icons.lock, color: AppColors.mapPrimary),
            label: 'Hideouts',
          ),
          NavigationDestination(
            icon: Icon(
              Icons.person_outline,
              color: night ? Colors.white70 : AppColors.mapSubtext,
            ),
            selectedIcon: const Icon(Icons.person, color: AppColors.mapPrimary),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
