import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/sdes_theme.dart';
import 'main_navigation.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late AnimationController _logoController;
  late AnimationController _progressController;
  late AnimationController _fadeController;
  late Animation<double> _logoScale;
  late Animation<double> _logoOpacity;
  late Animation<double> _progressAnim;
  late Animation<double> _fadeAnim;

  String _statusText = 'INITIALIZING EXECUTION ENGINE...';
  final List<String> _bootSteps = const [
    'INITIALIZING EXECUTION ENGINE...',
    'LOADING LIQUID GLASS LAYER...',
    'SYNCING SCHEDULE MATRIX...',
    'SYSTEM READY • LAUNCHING',
  ];
  int _stepIndex = 0;
  bool _navigating = false;
  Timer? _stepTimer;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
    _logoScale = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );
    _logoOpacity = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeInOut),
    );

    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1900),
    );
    _progressAnim = CurvedAnimation(parent: _progressController, curve: Curves.easeInOut);
    _progressController.forward();

    _fadeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    _stepTimer = Timer.periodic(const Duration(milliseconds: 520), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      if (_stepIndex < _bootSteps.length - 1) {
        setState(() {
          _stepIndex++;
          _statusText = _bootSteps[_stepIndex];
        });
      } else {
        t.cancel();
        _fadeController.forward().then((_) {
          if (mounted) _finishBoot();
        });
      }
    });
  }

  /// Clean, non-hostile launch transition:
  /// First launch -> 3-step Liquid Glass onboarding.
  /// Returning user -> straight into MainNavigation.
  Future<void> _finishBoot() async {
    if (_navigating || !mounted) return;
    _navigating = true;

    bool onboardingDone = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboardingDone = prefs.getBool('sdes_onboarding_done') ?? false;
    } catch (_) {}

    if (!mounted) return;
    final Widget next = onboardingDone ? const MainNavigation() : const OnboardingScreen();
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => next,
        transitionDuration: const Duration(milliseconds: 480),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _stepTimer?.cancel();
    _logoController.dispose();
    _progressController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: Stack(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(gradient: SDESColors.bgGradient),
          ),
          // Soft radial aurora glows
          Positioned(top: -110, left: -100, child: _auroraOrb(SDESColors.violet, 380, 0.28)),
          Positioned(bottom: -120, right: -90, child: _auroraOrb(SDESColors.cyan, 360, 0.24)),
          Positioned(
            top: MediaQuery.of(context).size.height * 0.36,
            left: -80,
            child: _auroraOrb(const Color(0xFF6366F1), 240, 0.16),
          ),

          // Twinkling star particles
          ..._buildStars(),

          // Subtle futuristic grid overlay
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),

          // Main animated content
          FadeTransition(
            opacity: Tween<double>(begin: 1.0, end: 0.0).animate(_fadeAnim),
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (_, child) => Transform.scale(
                            scale: _logoScale.value,
                            child: Opacity(opacity: _logoOpacity.value, child: child),
                          ),
                          child: _buildLogo(),
                        ),
                        const SizedBox(height: 30),
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Colors.white, Color(0xFFCBD5E1), Color(0xFF38BDF8)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ).createShader(bounds),
                          child: Text(
                            'SDES',
                            style: SDESFonts.display(
                              size: 46,
                              weight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'YOUR EXECUTION COMPANION',
                          style: SDESFonts.mono(
                            size: 11,
                            weight: FontWeight.w700,
                            color: SDESColors.cyanLight.withOpacity(0.95),
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Structured Daily Execution System',
                          style: SDESFonts.body(
                            size: 12,
                            color: SDESColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 36),
                        // Frosted glass status pill
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.06),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white.withOpacity(0.14)),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const _AnimatedDot(color: SDESColors.cyanLight),
                                  const SizedBox(width: 9),
                                  Text(
                                    _statusText,
                                    style: SDESFonts.mono(
                                      size: 10,
                                      weight: FontWeight.w600,
                                      color: SDESColors.textSecondary,
                                      letterSpacing: 0.6,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: 210,
                          child: AnimatedBuilder(
                            animation: _progressAnim,
                            builder: (_, __) => Stack(
                              children: [
                                Container(
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.10),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                                Container(
                                  height: 4,
                                  width: 210 * _progressAnim.value,
                                  decoration: BoxDecoration(
                                    gradient: SDESColors.violetCyanGradient,
                                    borderRadius: BorderRadius.circular(999),
                                    boxShadow: [
                                      BoxShadow(
                                        color: SDESColors.cyanLight.withOpacity(0.65),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 36),
                    child: Column(
                      children: [
                        Text(
                          'Discipline today.',
                          style: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
                        ),
                        Text(
                          'A better tomorrow.',
                          style: SDESFonts.body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: SDESColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _footerTag('SECURE'),
                            _dot(),
                            _footerTag('LOCAL-FIRST'),
                            _dot(),
                            _footerTag('SYNCHRONIZED'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: Colors.white.withOpacity(0.32), width: 1.5),
        boxShadow: [
          BoxShadow(color: SDESColors.violet.withOpacity(0.55), blurRadius: 34, spreadRadius: 4),
          BoxShadow(color: SDESColors.cyan.withOpacity(0.35), blurRadius: 22),
        ],
      ),
      child: Center(
        child: Text(
          'S',
          style: SDESFonts.display(
            size: 52,
            weight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _auroraOrb(Color color, double size, double opacity) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color.withOpacity(opacity),
              color.withOpacity(opacity * 0.28),
              Colors.transparent,
            ],
            stops: const [0.0, 0.48, 1.0],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildStars() {
    final rng = [
      [0.20, 0.17, 4.0],
      [0.78, 0.25, 6.0],
      [0.14, 0.38, 2.5],
      [0.84, 0.45, 4.0],
      [0.19, 0.62, 4.0],
      [0.72, 0.74, 2.5],
      [0.35, 0.82, 5.0],
      [0.62, 0.12, 4.0],
    ];
    final size = MediaQuery.of(context).size;
    return rng
        .map((s) => Positioned(
              left: size.width * s[0],
              top: size.height * s[1],
              child: _StarParticle(size: s[2]),
            ))
        .toList();
  }

  Widget _footerTag(String t) => Text(
        t,
        style: SDESFonts.mono(size: 9, color: SDESColors.textMuted, letterSpacing: 1.5),
      );
  Widget _dot() => const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6),
        child: Text('•', style: TextStyle(color: SDESColors.cyanLight, fontSize: 10)),
      );
}

class _StarParticle extends StatefulWidget {
  final double size;
  const _StarParticle({required this.size});

  @override
  State<_StarParticle> createState() => _StarParticleState();
}

class _StarParticleState extends State<_StarParticle> with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: (2400 + (widget.size * 380)).toInt()),
    )..repeat(reverse: true);
    _a = Tween<double>(begin: 0.18, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Opacity(
        opacity: _a.value,
        child: Container(
          width: widget.size / 2,
          height: widget.size / 2,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.white),
        ),
      ),
    );
  }
}

class _AnimatedDot extends StatefulWidget {
  final Color color;
  const _AnimatedDot({required this.color});

  @override
  State<_AnimatedDot> createState() => _AnimatedDotState();
}

class _AnimatedDotState extends State<_AnimatedDot> with SingleTickerProviderStateMixin {
  late AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 950))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: 0.4 + _c.value * 0.6,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.024)
      ..strokeWidth = 0.5;
    const spacing = 26.0;
    for (double x = 0; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_GridPainter _) => false;
}
