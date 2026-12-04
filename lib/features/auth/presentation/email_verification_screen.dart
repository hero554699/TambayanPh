import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_providers.dart';
import 'auth_widgets.dart';

class EmailVerificationScreen extends ConsumerStatefulWidget {
  const EmailVerificationScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<EmailVerificationScreen> createState() => _EmailVerificationScreenState();
}

class _EmailVerificationScreenState extends ConsumerState<EmailVerificationScreen> {
  bool _checking = false;
  bool _sending = false;
  String? _notice;
  String? _error;

  Future<void> _checkVerification() async {
    setState(() {
      _checking = true;
      _notice = null;
      _error = null;
    });
    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.reloadCurrentUser();
      if (repository.currentUser?.emailVerified == true) {
        ref.invalidate(authStateProvider);
      } else if (mounted) {
        setState(() => _notice = 'The email is not verified yet. Open the link we sent, then check again.');
      }
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t check verification status. Please try again.');
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  Future<void> _resendEmail() async {
    setState(() {
      _sending = true;
      _notice = null;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendEmailVerification();
      if (mounted) setState(() => _notice = 'A new verification link was sent to your inbox.');
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t send the verification email. Wait a moment and try again.');
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _signOut() async {
    try {
      await ref.read(authRepositoryProvider).signOut();
    } catch (_) {
      if (mounted) setState(() => _error = 'Couldn’t sign out. Please try again.');
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 58,
              height: 58,
              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(19)),
              child: const Icon(Icons.mark_email_unread_outlined, color: AppColors.primary, size: 27),
            ),
            const SizedBox(height: 22),
            Text('ONE QUICK CHECK',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800, letterSpacing: .45)),
            const SizedBox(height: 9),
            Text('Verify your\nemail address',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 36, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 12),
            Text('To keep your account recoverable, confirm that you can access this inbox.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext, height: 1.45)),
            const SizedBox(height: 22),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.mail_outline_rounded, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Verify this email address', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.subtext)),
                        const SizedBox(height: 3),
                        Text(widget.email, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Text('Open the verification email and tap its link. If you don’t see it, check your spam folder or request another below.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.subtext, height: 1.45)),
            if (_notice != null) ...[
              const SizedBox(height: 14),
              _FeedbackBox(message: _notice!, isError: false),
            ],
            if (_error != null) ...[
              const SizedBox(height: 14),
              _FeedbackBox(message: _error!, isError: true),
            ],
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: FilledButton.tonal(
                onPressed: _checking ? null : _checkVerification,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primaryTint,
                  foregroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _checking
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('I’ve verified my email', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 54,
              child: OutlinedButton(
                onPressed: _sending ? null : _resendEmail,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.text,
                  side: const BorderSide(color: AppColors.primaryTint),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                ),
                child: _sending
                    ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Text('Resend verification email'),
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton(
                onPressed: _signOut,
                child: const Text('Use a different email address'),
              ),
            ),
          ],
        ),
      );
}

class _FeedbackBox extends StatelessWidget {
  const _FeedbackBox({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isError ? AppColors.authErrorBackground : AppColors.primaryTint,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          message,
          style: TextStyle(color: isError ? AppColors.authErrorText : AppColors.text, fontSize: 12),
        ),
      );
}
