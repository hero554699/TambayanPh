import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/format/ui_format.dart';
import '../application/auth_providers.dart';
import '../../profile/presentation/main_shell.dart';
import 'email_verification_screen.dart';
import 'welcome_screen.dart';

class AuthGate extends ConsumerWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    return auth.when(
      data: (user) {
        if (user == null) return const WelcomeScreen();
        if (user.email != null && !user.emailVerified) {
          return EmailVerificationScreen(email: user.email!);
        }
        return const MainShell();
      },
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        // freebuff fixed this
        body: Center(
          child: Text(
            'Unable to check sign-in status. ${friendlyErrorMessage(error)}',
          ),
        ),
      ),
    );
  }
}
