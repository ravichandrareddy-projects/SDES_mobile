import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/sdes_theme.dart';
import '../providers/settings_provider.dart';
import 'main_navigation.dart';
import '../providers/schedule_provider.dart';
import 'onboarding_screen.dart';

/// Bright, clean Daylight Focus Splash Screen for SDOES (Strict Discipline Obsessed EGO System).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _fadeIn;
  late Animation<double> _scaleIn;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();

    // Non-blocking background catalog of downloaded apps ONLY (no files/photos)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        unawaited(context.read<SettingsProvider>().scanInstalledAppsInBackground());
      }
    });

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();

    _fadeIn = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _scaleIn = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutBack),
    );

    Future.delayed(const Duration(milliseconds: 1600), _finishBoot);
  }

  Future<void> _finishBoot() async {
    if (_navigated || !mounted) return;
    _navigated = true;

    bool onboardingDone = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboardingDone = prefs.containsKey('sdes_social_only') && (prefs.getBool('sdes_onboarding_v5_done') ?? false);
    } catch (_) {}

    if (!mounted) return;
    final hasTimer = context.read<ScheduleProvider>().current(DateTime.now()) != null;
    final Widget next = onboardingDone || hasTimer ? const MainNavigation() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => next,
        transitionDuration: const Duration(milliseconds: 420),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: SDESColors.heroSkyGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeIn,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(width: double.infinity),
                const Spacer(),
                ScaleTransition(
                  scale: _scaleIn,
                  child: Column(
                    children: [
                      // Crisp elevated white emblem
                      Container(
                        width: 92,
                        height: 92,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0F172A).withOpacity(0.10),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                              gradient: SDESColors.violetCyanGradient,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Icon(
                              Icons.shield_rounded,
                              color: Colors.white,
                              size: 32,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'SDOES',
                        style: SDESFonts.display(
                          size: 40,
                          weight: FontWeight.w900,
                          color: SDESColors.ink,
                          letterSpacing: 6,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Strict Discipline Obsessed EGO System',
                        style: SDESFonts.body(
                          size: 14,
                          weight: FontWeight.w600,
                          color: SDESColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.only(bottom: 36),
                  child: SizedBox(
                    width: 120,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: const LinearProgressIndicator(
                        minHeight: 4,
                        backgroundColor: Color(0x440B1220),
                        valueColor: AlwaysStoppedAnimation<Color>(SDESColors.ink),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
