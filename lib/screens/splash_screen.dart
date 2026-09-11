import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../providers/reminder_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'main_navigation.dart';
import 'permissions_setup_screen.dart';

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

  String _statusText = 'INITIALIZING EXECUTION SYSTEM...';
  final List<String> _bootSteps = [
    'INITIALIZING EXECUTION SYSTEM...',
    'VERIFYING ENFORCER ENGINE...',
    'SYNCHRONIZING APP RESTRICTIONS...',
    'LOADING SCHEDULE MATRIX...',
    'REQUESTING REQUIRED PERMISSIONS...',
    'SYSTEM READY • LAUNCHING LAYER',
  ];
  int _stepIndex = 0;
  bool _navigating = false;

  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat(reverse: true);
    _logoScale = Tween<double>(begin: 1.0, end: 1.04).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeInOut));
    _logoOpacity = Tween<double>(begin: 0.8, end: 1.0).animate(CurvedAnimation(parent: _logoController, curve: Curves.easeInOut));

    _progressController = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200));
    _progressAnim = CurvedAnimation(parent: _progressController, curve: Curves.easeInOut);
    _progressController.forward();

    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    _fadeAnim = CurvedAnimation(parent: _fadeController, curve: Curves.easeIn);

    // Boot step ticker
    Timer.periodic(const Duration(milliseconds: 700), (t) {
      if (!mounted) { t.cancel(); return; }
      if (_stepIndex < _bootSteps.length - 1) {
        setState(() { _stepIndex++; _statusText = _bootSteps[_stepIndex]; });
      } else {
        t.cancel();
        _fadeController.forward().then((_) {
          if (mounted) _finishBoot();
        });
      }
    });
  }

  /// Startup permission gate: runtime dialogs first, then special-access
  /// check. App continues to MainNavigation ONLY when core access is granted,
  /// otherwise user lands on Permission Steps (1-tap enable) first.
  Future<void> _finishBoot() async {
    if (_navigating) return;
    _navigating = true;

    // 1. Runtime system dialogs (need a live Activity — that's why they run
    // here and not in main()). Android 13+: post notifications. Android 12+:
    // exact alarms. Without these, alerts are silently blocked.
    try {
      await Provider.of<ReminderProvider>(context, listen: false)
          .requestPostNotifications();
    } catch (_) {}
    try {
      await Provider.of<ReminderProvider>(context, listen: false)
          .requestExactAlarms();
    } catch (_) {}
    if (!mounted) return;

    // 2. Special-access states (notification listener, overlay,
    // accessibility, device admin, battery, exact alarm, usage).
    bool coreReady = false;
    try {
      final perms =
          Provider.of<SystemPermissionsProvider>(context, listen: false);
      await perms.refresh();
      coreReady = perms.coreReady;
    } catch (_) {}
    if (!mounted) return;

    // 3. Route: granted -> app, missing -> permission steps gate.
    final Widget next = coreReady
        ? const MainNavigation()
        : const PermissionsSetupScreen(isStartupGate: true);
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => next,
        transitionDuration: const Duration(milliseconds: 600),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _logoController.dispose();
    _progressController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bgDeep,
      body: Stack(
        children: [
          // Cosmic ambient glows
          Positioned(top: -60, left: -60, child: _glowBlob(SDESColors.violet, 300, 0.12)),
          Positioned(bottom: -80, right: -60, child: _glowBlob(SDESColors.cyan, 260, 0.10)),
          Positioned(top: MediaQuery.of(context).size.height * 0.4, left: -40, child: _glowBlob(SDESColors.violet.withOpacity(0.5), 180, 0.08)),

          // Star particles
          ..._buildStars(),

          // Grid scanlines overlay
          Positioned.fill(child: CustomPaint(painter: _GridPainter())),

          // Main content
          FadeTransition(
            opacity: Tween<double>(begin: 1.0, end: 0.0).animate(_fadeAnim),
            child: SafeArea(
              child: Column(
                children: [
                  // Logo section
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Logo
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (_, child) => Transform.scale(
                            scale: _logoScale.value,
                            child: Opacity(opacity: _logoOpacity.value, child: child),
                          ),
                          child: _buildLogo(),
                        ),
                        const SizedBox(height: 32),
                        // SDES wordmark
                        ShaderMask(
                          shaderCallback: (bounds) => const LinearGradient(
                            colors: [Colors.white, Color(0xFFCBD5E1), Color(0xFF38BDF8)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ).createShader(bounds),
                          child: const Text(
                            'SDES',
                            style: TextStyle(
                              fontFamily: 'SpaceGrotesk',
                              fontSize: 44,
                              fontWeight: FontWeight.w900,
                              color: Colors.white,
                              letterSpacing: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'YOUR EXECUTION COMPANION',
                          style: TextStyle(
                            fontFamily: 'JetBrainsMono',
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: SDESColors.cyan.withOpacity(0.9),
                            letterSpacing: 3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Structured Daily Execution System',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 12,
                            color: SDESColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: 40),
                        // Status indicator
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          decoration: BoxDecoration(
                            color: SDESColors.surface.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: SDESColors.borderSlate),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _AnimatedDot(color: SDESColors.cyan),
                              const SizedBox(width: 8),
                              Text(
                                _statusText,
                                style: const TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w500,
                                  color: SDESColors.textSecondary,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        // Progress bar
                        SizedBox(
                          width: 200,
                          child: AnimatedBuilder(
                            animation: _progressAnim,
                            builder: (_, __) => Stack(
                              children: [
                                Container(
                                  height: 3,
                                  decoration: BoxDecoration(
                                    color: SDESColors.borderSlate,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                                Container(
                                  height: 3,
                                  width: 200 * _progressAnim.value,
                                  decoration: BoxDecoration(
                                    gradient: SDESColors.violetCyanGradient,
                                    borderRadius: BorderRadius.circular(2),
                                    boxShadow: [BoxShadow(color: SDESColors.cyan.withOpacity(0.6), blurRadius: 6)],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Footer
                  Padding(
                    padding: const EdgeInsets.only(bottom: 40),
                    child: Column(
                      children: [
                        const Text('Discipline today.', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textSecondary)),
                        const Text('A better tomorrow.', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: SDESColors.textPrimary)),
                        const SizedBox(height: 16),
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
                        const SizedBox(height: 24),
                        Container(width: 128, height: 4, decoration: BoxDecoration(color: SDESColors.textMuted.withOpacity(0.4), borderRadius: BorderRadius.circular(2))),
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
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          colors: [Color(0xFF8B5CF6), Color(0xFF06B6D4)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: SDESColors.violet.withOpacity(0.5), blurRadius: 30, spreadRadius: 5),
          BoxShadow(color: SDESColors.cyan.withOpacity(0.3), blurRadius: 20),
        ],
      ),
      child: const Center(
        child: Text(
          'S',
          style: TextStyle(
            fontFamily: 'SpaceGrotesk',
            fontSize: 52,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _glowBlob(Color color, double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color.withOpacity(opacity),
      ),
    );
  }

  List<Widget> _buildStars() {
    final rng = [
      [0.22, 0.18, 4.0], [0.78, 0.28, 6.0], [0.14, 0.38, 2.0],
      [0.84, 0.46, 4.0], [0.19, 0.62, 4.0], [0.72, 0.74, 2.0],
      [0.35, 0.82, 6.0], [0.62, 0.12, 4.0],
    ];
    return rng.map((s) => Positioned(
      left: MediaQuery.of(context).size.width * s[0],
      top: MediaQuery.of(context).size.height * s[1],
      child: _StarParticle(size: s[2]),
    )).toList();
  }

  Widget _footerTag(String t) => Text(t, style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 9, color: SDESColors.textMuted, letterSpacing: 1.5));
  Widget _dot() => const Padding(padding: EdgeInsets.symmetric(horizontal: 6), child: Text('•', style: TextStyle(color: SDESColors.cyan, fontSize: 9)));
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
    _c = AnimationController(vsync: this, duration: Duration(milliseconds: (2500 + (widget.size * 400)).toInt()))..repeat(reverse: true);
    _a = Tween<double>(begin: 0.15, end: 1.0).animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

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
    _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000))..repeat(reverse: true);
  }

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) => Opacity(
        opacity: 0.4 + _c.value * 0.6,
        child: Container(width: 6, height: 6, decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color)),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.025)
      ..strokeWidth = 0.5;
    const spacing = 24.0;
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
