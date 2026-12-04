import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_providers.dart';
import 'auth_error_message.dart';
import 'auth_widgets.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _hidePassword = true;
  String? _error;
  bool _credentialError = false;
  bool _emailValidationError = false;
  bool _passwordValidationError = false;

  bool get _busy => _loading || _googleLoading;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final validEmail = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(_email.text.trim());
    final missingPassword = _password.text.isEmpty;
    if (!validEmail || missingPassword) {
      setState(() {
        _loading = false;
        _error = 'validation';
        _credentialError = false;
        _emailValidationError = !validEmail;
        _passwordValidationError = missingPassword;
      });
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
      _credentialError = false;
      _emailValidationError = false;
      _passwordValidationError = false;
    });
    try {
      await ref.read(authRepositoryProvider).signIn(_email.text.trim(), _password.text);
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) {
        setState(() {
          _credentialError = isCredentialMismatch(error);
          _emailValidationError = false;
          _passwordValidationError = false;
          _error = authErrorMessage(error);
        });
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
      _credentialError = false;
      _emailValidationError = false;
      _passwordValidationError = false;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
    } catch (error) {
      if (mounted) {
        setState(() {
          _credentialError = false;
          _error = isSignInCancelled(error) ? null : authErrorMessage(error);
        });
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
  }

  void _clearLoginError(String _) {
    if (_error == null && !_credentialError) return;
    setState(() {
      _error = null;
      _credentialError = false;
      _emailValidationError = false;
      _passwordValidationError = false;
    });
  }

  @override
  Widget build(BuildContext context) => AuthPage(
        showBack: true,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'WELCOME BACK!',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .45,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your people\nare right here.',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 40,
                      height: 1.04,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.55,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                'Welcome back. Log in to reconnect.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext),
              ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                _AuthError(
                  title: _credentialError
                      ? 'Email or password doesn’t match.'
                      : _emailValidationError
                          ? 'Check your email address.'
                          : _passwordValidationError
                              ? 'Enter your password.'
                              : 'We couldn’t log you in.',
                  message: _credentialError
                      ? 'Try again, or reset your password.'
                      : _emailValidationError
                          ? 'Enter a valid email to continue.'
                          : _passwordValidationError
                              ? 'Your password is needed to sign in.'
                              : _error!,
                ),
                const SizedBox(height: 14),
              ] else
                const SizedBox(height: 26),
              _FieldCaption('Email'),
              const SizedBox(height: 8),
              AuthField(
                controller: _email,
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                showIcon: false,
                showLabel: false,
                hasError: _emailValidationError,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.email],
                onChanged: _clearLoginError,
                validator: (value) => value == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim()) ? 'Enter a valid email address.' : null,
              ),
              const SizedBox(height: 18),
              _FieldCaption('Password'),
              const SizedBox(height: 8),
              AuthField(
                controller: _password,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                showIcon: false,
                showLabel: false,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.password],
                onToggleVisibility: () => setState(() => _hidePassword = !_hidePassword),
                onChanged: _clearLoginError,
                hasError: _credentialError || _passwordValidationError,
                validator: (value) => value == null || value.isEmpty ? 'Enter your password.' : null,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _busy
                      ? null
                      : () => Navigator.of(context).push(MaterialPageRoute<void>(
                            builder: (_) => ForgotPasswordScreen(initialEmail: _email.text.trim()),
                          )),
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8)),
                  child: const Text('Forgot password?', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                ),
              ),
              AuthSubmitButton(loading: _loading, label: 'Log in', onPressed: _busy ? null : _submit),
              const SizedBox(height: 18),
              const _OrDivider(),
              const SizedBox(height: 18),
              GoogleSignInButton(loading: _googleLoading, onPressed: _busy ? null : _signInWithGoogle),
              const SizedBox(height: 30),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('New around here? ', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.subtext)),
                    TextButton(
                      onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)),
                      child: const Text('Join Tambayan', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.verified_user_outlined, size: 14, color: AppColors.subtext.withValues(alpha: .85)),
                  const SizedBox(width: 6),
                  Text('A safe space starts with a secure login.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, color: AppColors.subtext)),
                ],
              ),
            ],
          ),
        ),
      );
}

class _FieldCaption extends StatelessWidget {
  const _FieldCaption(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700));
}

class _OrDivider extends StatelessWidget {
  const _OrDivider();

  @override
  Widget build(BuildContext context) => Row(
        children: [
          const Expanded(child: Divider(color: AppColors.primaryTint)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text('OR', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.subtext, fontWeight: FontWeight.w600)),
          ),
          const Expanded(child: Divider(color: AppColors.primaryTint)),
        ],
      );
}

class _AuthError extends StatelessWidget {
  const _AuthError({required this.title, required this.message});
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(color: AppColors.authErrorBackground, borderRadius: BorderRadius.circular(14)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.authError, size: 19),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(color: AppColors.authErrorText, fontSize: 12, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 3),
                  Text(message, style: const TextStyle(color: AppColors.authErrorText, fontSize: 11, height: 1.25)),
                ],
              ),
            ),
          ],
        ),
      );
}
