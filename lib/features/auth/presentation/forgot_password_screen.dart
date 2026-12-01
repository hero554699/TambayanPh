import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_providers.dart';
import 'auth_error_message.dart';
import 'auth_widgets.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  late final TextEditingController _email;
  final _formKey = GlobalKey<FormState>();
  bool _loading = false;
  bool _sent = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _sendResetLink() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).sendPasswordResetEmail(_email.text.trim());
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        showBack: true,
        child: _sent ? _success(context) : _form(context),
      );

  Widget _form(BuildContext context) => Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.key_outlined, color: AppColors.primary),
            ),
            const SizedBox(height: 20),
            Text('LET’S GET YOU BACK',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800, letterSpacing: .4)),
            const SizedBox(height: 9),
            Text('Forgot your\npassword?',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -.5)),
            const SizedBox(height: 10),
            Text('No worries, it happens. Enter the email linked to your account.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext, height: 1.45)),
            const SizedBox(height: 26),
            Text('Email', style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            AuthField(
              controller: _email,
              label: 'Email',
              icon: Icons.mail_outline_rounded,
              showLabel: false,
              showIcon: false,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              validator: (value) => value == null || !value.contains('@') ? 'Enter a valid email address.' : null,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(14)),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.mark_email_unread_outlined, color: AppColors.primary, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('A reset link, straight to your inbox', style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w800)),
                        const SizedBox(height: 4),
                        Text('If this email matches an account, we’ll send a secure reset link.',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.subtext, height: 1.4)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            ],
            const SizedBox(height: 20),
            AuthSubmitButton(loading: _loading, label: 'Send reset link', onPressed: _sendResetLink),
          ],
        ),
      );

  Widget _success(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(color: AppColors.primaryTint, borderRadius: BorderRadius.circular(19)),
            child: const Icon(Icons.mark_email_read_outlined, color: AppColors.primary, size: 27),
          ),
          const SizedBox(height: 20),
          Text('CHECK YOUR INBOX',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800, letterSpacing: .4)),
          const SizedBox(height: 9),
          Text('Your reset link\nis on its way.',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 34, height: 1.05, fontWeight: FontWeight.w900, letterSpacing: -.5)),
          const SizedBox(height: 12),
          Text('Check ${_email.text.trim()} for a secure link to reset your password.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext, height: 1.45)),
          const SizedBox(height: 28),
          AuthSubmitButton(loading: false, label: 'Back to log in', onPressed: () => Navigator.of(context).pop()),
        ],
      );
}
