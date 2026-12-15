import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/format/ui_format.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_providers.dart';
import '../../map/presentation/map_location_permission_screen.dart';
import '../providers/settings_providers.dart';
import 'legal_documents_screen.dart';
import 'profile_edit_screen.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});
  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _working = false;

  Future<void> _changePassword() async {
    final user = FirebaseAuth.instance.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      _message('There is no email address on this account.');
      return;
    }
    if (!user.providerData.any(
      (provider) => provider.providerId == 'password',
    )) {
      _message(
        'This account uses Google sign-in and has no password to reset.',
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _message('Password reset instructions were sent to $email.');
    } catch (error) {
      _message(
        'Could not send the reset email. ${friendlyErrorMessage(error)}',
      );
    }
  }

  Future<void> _chooseNightTheme(String current) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.mapBackground,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Night-owl theme',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ),
              const SizedBox(height: 8),
              for (final option in ['Auto', 'On', 'Off'])
                RadioListTile<String>(
                  value: option,
                  groupValue: current,
                  activeColor: AppColors.mapPrimary,
                  title: Text(
                    option == 'On'
                        ? 'Always on'
                        : option == 'Off'
                        ? 'Always off'
                        : 'Auto',
                  ),
                  subtitle: Text(switch (option) {
                    'On' => 'Use the dark map theme all the time.',
                    'Off' => 'Keep the map in its light theme.',
                    _ => 'Use the dark map theme after 6 PM.',
                  }),
                  onChanged: (value) => Navigator.pop(context, value),
                ),
            ],
          ),
        ),
      ),
    );
    if (selected == null) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'nightTheme': selected,
      }, SetOptions(merge: true));
      ref.invalidate(nightThemePreferenceProvider);
    } catch (error) {
      _message(
        'Could not save the appearance setting. ${friendlyErrorMessage(error)}',
      );
    }
  }

  Future<void> _signOut() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You can sign back in any time.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _working = true);
    try {
      await ref.read(authRepositoryProvider).signOut();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      _message('Could not log out. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _deleteAccount() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text(
          'This permanently deletes your sign-in account. Firebase may ask you to sign in again first. Spots and reviews you shared will remain in the community.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.authError),
            child: const Text('Delete account'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _working = true);
    try {
      await FirebaseAuth.instance.currentUser?.delete();
    } catch (error) {
      _message('Could not delete the account. ${friendlyErrorMessage(error)}');
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _openLocation() async {
    await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => const _LocationSettingsScreen()),
    );
  }

  void _openHelp() => showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.mapBackground,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Help',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 10),
            const Text(
              'Need help with a spot, review, or hideout invite? Open the spot details to report an issue, or ask the person who shared the invite to send a fresh link.',
              style: TextStyle(color: AppColors.mapSubtext, height: 1.45),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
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

  void _openAbout() => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => const _AboutSettingsScreen()));

  @override
  Widget build(BuildContext context) {
    final theme = ref.watch(nightThemePreferenceProvider).value ?? 'Auto';
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(
        title: const Text(
          'Settings',
          style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
        children: [
          _SettingsSection(
            title: 'ACCOUNT',
            rows: [
              _SettingsRow(
                icon: Icons.person_outline,
                title: 'Edit profile',
                onTap: () => Navigator.of(context).push<bool>(
                  MaterialPageRoute(builder: (_) => const ProfileEditScreen()),
                ),
              ),
              _SettingsRow(
                icon: Icons.lock_outline,
                title: 'Change password',
                showDivider: false,
                onTap: _working ? null : _changePassword,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            title: 'APPEARANCE',
            rows: [
              _SettingsRow(
                icon: Icons.dark_mode_outlined,
                title: 'Night-owl theme',
                iconColor: AppColors.mapTertiary,
                iconBackground: AppColors.mapTertiaryTint,
                trailingText: theme,
                showDivider: false,
                onTap: () => _chooseNightTheme(theme),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            title: 'APP & SUPPORT',
            rows: [
              _SettingsRow(
                icon: Icons.location_on_outlined,
                title: 'Location',
                onTap: _openLocation,
              ),
              _SettingsRow(
                icon: Icons.help_outline,
                title: 'Help',
                onTap: _openHelp,
              ),
              _SettingsRow(
                icon: Icons.info_outline,
                title: 'About',
                showDivider: false,
                onTap: _openAbout,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SettingsSection(
            rows: [
              _SettingsRow(
                icon: Icons.login,
                title: 'Log out',
                onTap: _working ? null : _signOut,
              ),
              _SettingsRow(
                icon: Icons.delete_outline,
                title: 'Delete account',
                iconColor: AppColors.authError,
                iconBackground: AppColors.authErrorBackground,
                titleColor: AppColors.authErrorText,
                showDivider: false,
                onTap: _working ? null : _deleteAccount,
              ),
            ],
          ),
          if (_working)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.rows, this.title});
  final String? title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title != null) ...[
        Padding(
          padding: const EdgeInsets.only(bottom: 7),
          child: Text(
            title!,
            style: const TextStyle(
              color: AppColors.mapSubtext,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
      ],
      Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.mapPrimaryTint),
        ),
        child: Column(children: rows),
      ),
    ],
  );
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.iconColor = AppColors.mapPrimary,
    this.iconBackground = AppColors.mapPrimaryTint,
    this.titleColor = AppColors.mapText,
    this.trailingText,
    this.showDivider = true,
  });
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final Color iconColor;
  final Color iconBackground;
  final Color titleColor;
  final String? trailingText;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 55,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          leading: Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: titleColor,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null) ...[
                Text(
                  trailingText!,
                  style: const TextStyle(
                    color: AppColors.mapTertiary,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 5),
              ],
              const Icon(Icons.chevron_right, color: AppColors.mapSubtext),
            ],
          ),
        ),
      ),
      if (showDivider)
        const Divider(
          height: 1,
          thickness: 1,
          indent: 55,
          color: AppColors.mapPrimaryTint,
        ),
    ],
  );
}

class _AboutSettingsScreen extends StatefulWidget {
  const _AboutSettingsScreen();
  @override
  State<_AboutSettingsScreen> createState() => _AboutSettingsScreenState();
}

class _AboutSettingsScreenState extends State<_AboutSettingsScreen> {
  DateTime? _termsAcceptedAt;

  @override
  void initState() {
    super.initState();
    _loadAcceptance();
  }

  Future<void> _loadAcceptance() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      final value = doc.data()?['termsAcceptedAt'];
      if (mounted && value is Timestamp) {
        setState(() => _termsAcceptedAt = value.toDate());
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.mapBackground,
    appBar: AppBar(
      title: const Text(
        'About',
        style: TextStyle(fontSize: 25, fontWeight: FontWeight.w900),
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mapPrimaryTint),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 148,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 150,
                      height: 140,
                      decoration: const BoxDecoration(
                        color: AppColors.mapPrimaryTint,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Positioned(
                      top: 14,
                      left: 36,
                      child: Transform.rotate(
                        angle: -.12,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 15,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mapSecondary,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            'Hello!',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 23,
                      left: 92,
                      child: Transform.rotate(
                        angle: .1,
                        child: Container(
                          width: 91,
                          height: 72,
                          decoration: BoxDecoration(
                            color: AppColors.mapPrimary,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Icon(
                            Icons.sentiment_satisfied_alt,
                            color: Colors.white,
                            size: 42,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      bottom: 28,
                      left: 38,
                      child: Transform.rotate(
                        angle: -.1,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 13,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.mapTertiaryTint,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: const Text(
                            'Tara!',
                            style: TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ),
                    const Positioned(
                      top: 28,
                      right: 38,
                      child: Icon(
                        Icons.auto_awesome,
                        color: AppColors.mapPrimary,
                        size: 22,
                      ),
                    ),
                    const Positioned(
                      bottom: 18,
                      right: 58,
                      child: Icon(
                        Icons.circle,
                        color: AppColors.mapSecondary,
                        size: 7,
                      ),
                    ),
                  ],
                ),
              ),
              const Text(
                'TambayanPH',
                style: TextStyle(fontSize: 29, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.mapPrimaryTint,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Version 1.0.0',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Padding(
          padding: EdgeInsets.only(bottom: 7),
          child: Text(
            'LEGAL',
            style: TextStyle(
              color: AppColors.mapSubtext,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mapPrimaryTint),
          ),
          child: Column(
            children: [
              _LegalRow(
                icon: Icons.description_outlined,
                title: 'Terms',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        TermsAndConditionsScreen(acceptedAt: _termsAcceptedAt),
                  ),
                ),
              ),
              const Divider(
                height: 1,
                indent: 55,
                color: AppColors.mapPrimaryTint,
              ),
              _LegalRow(
                icon: Icons.verified_user_outlined,
                title: 'Privacy Notice',
                showDivider: false,
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const PrivacyNoticeScreen(),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.mapPrimaryTint),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CREDITS',
                style: TextStyle(
                  color: AppColors.mapPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Thanks to everyone who shares a spot or checks in on a vibe.',
                style: TextStyle(color: AppColors.mapSubtext, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _LegalRow extends StatelessWidget {
  const _LegalRow({
    required this.icon,
    required this.title,
    required this.onTap,
    this.showDivider = true,
  });
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        leading: Container(
          width: 35,
          height: 35,
          decoration: BoxDecoration(
            color: AppColors.mapPrimaryTint,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Icon(icon, size: 19, color: AppColors.mapPrimary),
        ),
        title: Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        trailing: const Icon(
          Icons.open_in_new,
          size: 16,
          color: AppColors.mapSubtext,
        ),
        minTileHeight: 55,
      ),
      if (showDivider)
        const Divider(height: 1, indent: 55, color: AppColors.mapPrimaryTint),
    ],
  );
}

class _LocationSettingsScreen extends StatefulWidget {
  const _LocationSettingsScreen();
  @override
  State<_LocationSettingsScreen> createState() =>
      _LocationSettingsScreenState();
}

class _LocationSettingsScreenState extends State<_LocationSettingsScreen> {
  LocationPermission? _permission;
  bool? _serviceEnabled;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    try {
      final permission = await Geolocator.checkPermission();
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (mounted)
        setState(() {
          _permission = permission;
          _serviceEnabled = enabled;
        });
    } catch (_) {}
  }

  Future<void> _request() async {
    final location = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(builder: (_) => const MapLocationPermissionScreen()),
    );
    await _refresh();
    if (location != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location access is ready for nearby spots.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = _permission == null
        ? 'Checking…'
        : _permission == LocationPermission.deniedForever
        ? 'Blocked in device settings'
        : _permission == LocationPermission.denied
        ? 'Not allowed'
        : 'Allowed';
    return Scaffold(
      backgroundColor: AppColors.mapBackground,
      appBar: AppBar(title: const Text('Location')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppColors.mapPrimaryTint,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined, color: AppColors.mapPrimary),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Location is optional. TambayanPH uses it to show nearby spots and distance from you.',
                    style: TextStyle(height: 1.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.mapPrimaryTint),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Location access',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                Text(
                  'Permission: $status',
                  style: const TextStyle(color: AppColors.mapSubtext),
                ),
                Text(
                  'Device location: ${_serviceEnabled == null
                      ? 'Checking…'
                      : _serviceEnabled!
                      ? 'On'
                      : 'Off'}',
                  style: const TextStyle(color: AppColors.mapSubtext),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _request,
            icon: const Icon(Icons.my_location),
            label: const Text('Enable location access'),
          ),
          TextButton(
            onPressed: Geolocator.openAppSettings,
            child: const Text('Open device settings'),
          ),
        ],
      ),
    );
  }
}
