import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({super.key, required this.child, this.showBack = false});

  final Widget child;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 58,
              child: Row(
                children: [
                  SizedBox(
                    width: 64,
                    child: showBack
                        ? Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.primaryTint),
                            ),
                            child: IconButton(
                              tooltip: 'Go back',
                              onPressed: () => Navigator.of(context).maybePop(),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                              icon: const Icon(Icons.arrow_back_rounded, size: 18),
                            ),
                          )
                        : null,
                  ),
                  const Expanded(child: _BrandHeader()),
                  const SizedBox(width: 64),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 36, 24, 22),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AuthTitle extends StatelessWidget {
  const AuthTitle({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -.5)),
          const SizedBox(height: 7),
          Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.subtext, height: 1.45)),
        ],
      );
}

class AuthField extends StatelessWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.validator,
    this.obscureText = false,
    this.onToggleVisibility,
    this.showLabel = true,
    this.showIcon = true,
    this.hasError = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final String? Function(String?)? validator;
  final bool obscureText;
  final VoidCallback? onToggleVisibility;
  final bool showLabel;
  final bool showIcon;
  final bool hasError;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        autofillHints: autofillHints,
        textCapitalization: textCapitalization,
        validator: validator,
        obscureText: obscureText,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: showLabel ? label : null,
          prefixIcon: showIcon ? Icon(icon, size: 20) : null,
          suffixIcon: onToggleVisibility == null
              ? null
              : IconButton(
                  tooltip: obscureText ? 'Show password' : 'Hide password',
                  onPressed: onToggleVisibility,
                  icon: Icon(obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                ),
          border: hasError ? _errorBorder(context) : null,
          enabledBorder: hasError ? _errorBorder(context) : null,
          focusedBorder: hasError ? _errorBorder(context) : null,
        ),
      );

  OutlineInputBorder _errorBorder(BuildContext context) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Theme.of(context).colorScheme.error, width: 1.2),
      );
}

class GoogleSignInButton extends StatelessWidget {
  const GoogleSignInButton({super.key, required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 60,
        child: OutlinedButton(
          onPressed: loading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.text,
            backgroundColor: AppColors.card,
            side: const BorderSide(color: AppColors.primaryTint),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          child: loading
              ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/google_g_logo.png', width: 20, height: 20),
                    const SizedBox(width: 12),
                    const Text('Continue with Google', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ],
                ),
        ),
      );
}

class AuthSubmitButton extends StatelessWidget {
  const AuthSubmitButton({super.key, required this.loading, required this.label, required this.onPressed});
  final bool loading;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 60,
        child: FilledButton(
          onPressed: loading ? null : onPressed,
          style: FilledButton.styleFrom(shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
          child: loading
              ? const SizedBox.square(dimension: 21, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
        ),
      );
}

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.place_rounded, size: 36, color: AppColors.primary),
              const SizedBox(width: 3),
              Text('tambayan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: -.4)),
              const SizedBox(width: 4),
              Text('PH', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800)),
            ],
          ),
        ],
      );
}
