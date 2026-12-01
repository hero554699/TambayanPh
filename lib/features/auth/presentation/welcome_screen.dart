import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import 'auth_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.place_rounded, size: 34, color: AppColors.primary),
                        const SizedBox(width: 3),
                        Text('tambayan', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -.4)),
                        const SizedBox(width: 4),
                        Text('PH', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: AppColors.primary, fontWeight: FontWeight.w800)),
                        const Spacer(),
                        Text('Made for us.', style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700)),
                      ],
                    ),
                    const SizedBox(height: 36),
                    const _WelcomeIllustration(),
                    const SizedBox(height: 20),
                    Text('YOUR PEOPLE. YOUR PLACE.', style: Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w800, letterSpacing: .45)),
                    const SizedBox(height: 12),
                    Text(
                      'Good company.\nGreat hangouts.',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 38, fontWeight: FontWeight.w900, height: 1.04, letterSpacing: -.65),
                    ),
                    const SizedBox(height: 12),
                    Text('Find your circle, share your everyday, and feel a little more at home.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 15, color: AppColors.subtext, height: 1.5)),
                    const SizedBox(height: 34),
                    AuthSubmitButton(
                      loading: false,
                      label: 'Log in',
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const LoginScreen())),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 52,
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const RegisterScreen())),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          side: const BorderSide(color: AppColors.primaryTint),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        child: const Text('Create an account', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Center(
                      child: Text('A little conversation. A lot of connection.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11, color: AppColors.subtext)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _WelcomeIllustration extends StatelessWidget {
  const _WelcomeIllustration();

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 278,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final center = constraints.maxWidth / 2;
            return Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: 270,
                  height: 270,
                  decoration: const BoxDecoration(color: AppColors.primaryTint, shape: BoxShape.circle),
                ),
                Transform.rotate(
                  angle: .12,
                  child: Container(
                    width: 162,
                    height: 136,
                    decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(25)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _Eye(),
                            SizedBox(width: 25),
                            _Eye(),
                          ],
                        ),
                        const SizedBox(height: 6),
                        CustomPaint(size: const Size(50, 28), painter: _SmilePainter()),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: center - 150,
                  top: 23,
                  child: Transform.rotate(
                    angle: -.13,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 58, vertical: 16),
                      decoration: BoxDecoration(color: AppColors.secondary, borderRadius: BorderRadius.circular(16)),
                      child: const Text('Hello!', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
                Positioned(
                  left: center - 145,
                  bottom: 29,
                  child: Transform.rotate(
                    angle: -.09,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 43, vertical: 11),
                      decoration: BoxDecoration(color: AppColors.tertiaryTint, borderRadius: BorderRadius.circular(20)),
                      child: const Text('Tara!', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                    ),
                  ),
                ),
                Positioned(right: center - 136, top: 30, child: const Icon(Icons.auto_awesome, color: AppColors.primary, size: 32)),
                Positioned(right: center - 136, bottom: 47, child: const Icon(Icons.circle, color: AppColors.secondary, size: 9)),
              ],
            );
          },
        ),
      );
}

class _Eye extends StatelessWidget {
  const _Eye();
  @override
  Widget build(BuildContext context) => Container(width: 8, height: 11, decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle));
}

class _SmilePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(2, 2)
      ..quadraticBezierTo(size.width / 2, size.height + 9, size.width - 2, 2);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
