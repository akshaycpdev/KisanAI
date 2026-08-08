import 'package:flutter/material.dart';

import '../../services/api_service.dart';
import '../../services/auth_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../auth/login_screen.dart';
import '../navigation/bottom_nav_screen.dart';

/// Matches Stitch splash_screen_1 / splash_screen_2: gradient background,
/// pulsing logo card, fading title + subtitle, bouncing loading dots.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final AnimationController _fadeController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    Future.delayed(const Duration(seconds: 4), () async {
      if (!mounted) return;

      // Stay signed in across app restarts: if a session was already
      // saved (from a previous login/register), skip straight to the
      // app instead of asking the farmer to log in again. Only drop
      // them at the login screen if there's truly no saved session —
      // e.g. they never logged in, or they tapped Logout, which clears
      // it (see AuthService.logout).
      final currentUser = await AuthService.getCurrentUser();
      if (!mounted) return;

      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => currentUser != null ? const BottomNavScreen() : const LoginScreen(),
        ),
      );
    });

    // Render's free/lower tiers spin the backend down when idle, and
    // waking it back up can take 20-50+ seconds. Ping it now, in the
    // background, so that wake-up happens during the splash/login flow
    // instead of the first time the user actually needs data (e.g. the
    // Market screen, which used to time out at a hard 10s and looked
    // like the server was simply down). Deliberately not awaited - it
    // must never block navigation, and ApiService.checkHealth() already
    // swallows its own errors.
    ApiService.checkHealth();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.primaryContainer, AppColors.secondary],
          ),
        ),
        child: Stack(
          children: [
            // Ambient floating leaf icons
            Positioned(
              top: MediaQuery.of(context).size.height * 0.18,
              left: MediaQuery.of(context).size.width * 0.12,
              child: Icon(Icons.eco, color: Colors.white.withValues(alpha: 0.5), size: 56),
            ),
            Positioned(
              top: MediaQuery.of(context).size.height * 0.58,
              right: MediaQuery.of(context).size.width * 0.08,
              child: Icon(Icons.eco, color: AppColors.primaryFixedDim.withValues(alpha: 0.6), size: 80),
            ),
            Positioned(
              top: MediaQuery.of(context).size.height * 0.08,
              right: MediaQuery.of(context).size.width * 0.22,
              child: Icon(Icons.spa, color: AppColors.onPrimaryContainer.withValues(alpha: 0.5), size: 40),
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ScaleTransition(
                    scale: Tween(begin: 0.96, end: 1.04).animate(
                      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                        boxShadow: [
                          BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 30, offset: const Offset(0, 10)),
                        ],
                      ),
                      child: const Icon(Icons.eco, size: 96, color: Colors.white),
                    ),
                  ),
                  const SizedBox(height: 32),
                  FadeTransition(
                    opacity: _fadeController,
                    child: Column(
                      children: [
                        Text('KISANAI', style: AppTextStyles.displayLg(color: AppColors.onPrimary)),
                        const SizedBox(height: 8),
                        Text(
                          'Smart Farming Powered by AI',
                          style: AppTextStyles.titleLg(color: AppColors.primaryFixed)
                              .copyWith(fontWeight: FontWeight.w300, letterSpacing: 0.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 48),
                  FadeTransition(
                    opacity: _fadeController,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(3, (i) => _BounceDot(delayMs: i * 200)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BounceDot extends StatefulWidget {
  final int delayMs;
  const _BounceDot({required this.delayMs});

  @override
  State<_BounceDot> createState() => _BounceDotState();
}

class _BounceDotState extends State<_BounceDot> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    Future.delayed(Duration(milliseconds: widget.delayMs), () {
      if (mounted) _controller.repeat(reverse: true);
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return Transform.translate(
            offset: Offset(0, -8 * _controller.value),
            child: child,
          );
        },
        child: Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
