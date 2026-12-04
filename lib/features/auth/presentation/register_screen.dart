import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../application/auth_providers.dart';
import 'auth_error_message.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  bool _loading = false;
  bool _googleLoading = false;
  bool _accountCreated = false;
  bool _hidePassword = true;
  bool _hideConfirmPassword = true;
  String? _error;

  bool get _busy => _loading || _googleLoading;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).register(
            email: _email.text.trim(),
            password: _password.text,
            displayName: _name.text.trim(),
          );
      if (!mounted) return;
      setState(() => _accountCreated = true);
      try {
        await ref.read(authRepositoryProvider).sendEmailVerification();
      } catch (error) {
        if (mounted) setState(() => _error = authErrorMessage(error));
        return;
      }
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) setState(() => _error = authErrorMessage(error));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _googleLoading = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      if (mounted) {
        setState(() => _error = isSignInCancelled(error) ? null : authErrorMessage(error));
      }
    } finally {
      if (mounted) setState(() => _googleLoading = false);
    }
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
                'SIGN UP',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w800,
                      letterSpacing: .45,
                    ),
              ),
              const SizedBox(height: 9),
              Text(
                'Tara, join us!',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontSize: 34,
                      height: 1.05,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.55,
                    ),
              ),
              const SizedBox(height: 7),
              Text('Your next connection starts here.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext)),
              const SizedBox(height: 18),
              _FieldCaption('Name'),
              const SizedBox(height: 7),
              AuthField(
                controller: _name,
                label: 'Name',
                icon: Icons.person_outline_rounded,
                showIcon: false,
                showLabel: false,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.name],
                validator: (value) => value == null || value.trim().isEmpty ? 'Enter your name.' : null,
              ),
              const SizedBox(height: 12),
              _FieldCaption('Email'),
              const SizedBox(height: 7),
              AuthField(
                controller: _email,
                label: 'Email',
                icon: Icons.mail_outline_rounded,
                showIcon: false,
                showLabel: false,
                keyboardType: TextInputType.emailAddress,
                autofillHints: const [AutofillHints.newUsername],
                validator: (value) => value == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim()) ? 'Enter a valid email address.' : null,
              ),
              const SizedBox(height: 12),
              _FieldCaption('Password'),
              const SizedBox(height: 7),
              AuthField(
                controller: _password,
                label: 'Password',
                icon: Icons.lock_outline_rounded,
                showIcon: false,
                showLabel: false,
                obscureText: _hidePassword,
                autofillHints: const [AutofillHints.newPassword],
                onToggleVisibility: () => setState(() => _hidePassword = !_hidePassword),
                validator: (value) => value == null || value.length < 6 ? 'Use at least 6 characters.' : null,
              ),
              const SizedBox(height: 12),
              _FieldCaption('Confirm password'),
              const SizedBox(height: 7),
              AuthField(
                controller: _confirmPassword,
                label: 'Confirm password',
                icon: Icons.lock_outline_rounded,
                showIcon: false,
                showLabel: false,
                obscureText: _hideConfirmPassword,
                onToggleVisibility: () => setState(() => _hideConfirmPassword = !_hideConfirmPassword),
                validator: (value) => value != _password.text ? 'Passwords do not match.' : null,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                _RegisterError(message: _error!),
              ],
              const SizedBox(height: 18),
              AuthSubmitButton(
                loading: _loading,
                label: _accountCreated ? 'Continue to verification' : 'Create account',
                onPressed: _busy ? null : _accountCreated ? () => Navigator.of(context).pop() : _submit,
              ),
              const SizedBox(height: 16),
              const _OrDivider(),
              const SizedBox(height: 16),
              GoogleSignInButton(loading: _googleLoading, onPressed: _busy ? null : _signInWithGoogle),
              const SizedBox(height: 16),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('Already have an account? ', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.subtext)),
                    TextButton(
                      onPressed: _busy ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
                      style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 2)),
                      child: const Text('Log in', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Center(
                child: Text('A little conversation. A lot of connection.',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, color: AppColors.subtext)),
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

class _RegisterError extends StatelessWidget {
  const _RegisterError({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.errorContainer, borderRadius: BorderRadius.circular(12)),
        child: Text(message, style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer)),
      );
}
