import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/user_profile_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/cloud_auth_provider.dart';
import '../config/firebase_config.dart';
import 'main_navigation.dart';

/// Clean, airy 4-step Daylight Focus onboarding for SDES (Strict Discipline Enforcement System).
/// Visual storytelling first, zero permission walls upfront, smooth bottom-sheet cloud sign-in.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pager = PageController();
  int _page = 0;
  bool _useLaptop = false;
  bool _useExtension = false;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _goalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profile = context.read<UserProfileProvider>();
      final settings = context.read<SettingsProvider>();
      if (profile.name != 'Warrior') _nameCtrl.text = profile.name;
      if (profile.goal.isNotEmpty) _goalCtrl.text = profile.goal;
      setState(() {
        _useLaptop = settings.useDesktopCompanion;
        _useExtension = settings.useBrowserExtension;
      });
    });
  }

  @override
  void dispose() {
    _pager.dispose();
    _nameCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveProfileAndScope() async {
    final profile = context.read<UserProfileProvider>();
    final settings = context.read<SettingsProvider>();
    final n = _nameCtrl.text.trim();
    final g = _goalCtrl.text.trim();
    if (n.isNotEmpty) await profile.setName(n);
    if (g.isNotEmpty) await profile.setGoal(g);
    await settings.setDeviceScope(
      useDesktop: _useLaptop,
      useExtension: _useLaptop && _useExtension,
    );
  }

  Future<void> _finishOnboarding() async {
    await _saveProfileAndScope();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sdes_onboarding_v5_done', true);
    await prefs.setBool('sdes_onboarding_v4_done', true);
    await prefs.setBool('sdes_onboarding_v3_done', true);
    await prefs.setBool('sdes_onboarding_v2_done', true);
    await prefs.setBool('sdes_onboarding_done', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainNavigation(),
        transitionDuration: const Duration(milliseconds: 380),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _advance() async {
    if (_page == 1) {
      await context.read<SettingsProvider>().setDeviceScope(
            useDesktop: _useLaptop,
            useExtension: _useLaptop && _useExtension,
          );
    }
    if (_page < 3) {
      _pager.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else if (!_useLaptop) {
      await _finishOnboarding();
    } else {
      await _openCloudAuthSheet();
    }
  }

  Future<void> _openCloudAuthSheet() async {
    await _saveProfileAndScope();
    if (!mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _CloudSignInBottomSheet(
        initialName: _nameCtrl.text.trim(),
        onSignedIn: () {
          Navigator.of(ctx).pop();
          _finishOnboarding();
        },
        onContinueLocally: () {
          Navigator.of(ctx).pop();
          _finishOnboarding();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => PopScope<Object?>(
        canPop: _page == 0,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && _page > 0) {
            _pager.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
          }
        },
        child: _buildPage(context),
      );

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF8FF),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: SDESColors.heroSkyGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Clean minimal top progress bar + Skip
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 12, 20, 4),
                child: Row(
                  children: [
                    if (_page > 0)
                      GestureDetector(
                        onTap: () => _pager.previousPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                        ),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.75),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            size: 16,
                            color: SDESColors.ink,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 36),
                    const Spacer(),
                    Row(
                      children: List.generate(4, (i) {
                        final active = i == _page;
                        final done = i < _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          width: active ? 26 : 8,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: active || done ? SDESColors.ink : SDESColors.ink.withOpacity(0.18),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _finishOnboarding,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        child: Text(
                          'Skip',
                          style: SDESFonts.body(
                            size: 13.5,
                            weight: FontWeight.w600,
                            color: SDESColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: PageView(
                  controller: _pager,
                  onPageChanged: (i) => setState(() => _page = i),
                  children: [
                    _buildStep1Welcome(),
                    _buildStep2ShieldPreview(),
                    _buildStep3SyncAndAiPreview(),
                    _buildStep4Personalize(),
                  ],
                ),
              ),

              // Crisp bottom pill CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: SDESButton(
                        label: _page == 0
                            ? 'Get Started'
                            : (_page == 3
                                ? (_useLaptop ? 'Continue with Cloud Sync' : 'Enter SDES (Mobile Mode)')
                                : 'Continue'),
                        onTap: _advance,
                      ),
                    ),
                    if (_page == 3) ...[
                      const SizedBox(height: 12),
                      GestureDetector(
                        onTap: _useLaptop ? _finishOnboarding : _openCloudAuthSheet,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Text(
                            _useLaptop
                                ? 'Continue Locally (Pair via Wi-Fi LAN later)'
                                : 'Sign in with Cloud Backup (Optional)',
                            style: SDESFonts.body(
                              size: 14,
                              weight: FontWeight.w700,
                              color: SDESColors.ink,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStep1Welcome() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ValueHighlightRow(
            icon: Icons.phonelink_lock_rounded,
            title: 'Strict Cross-Device Lock',
            subtitle: 'Phone & Laptop stay unified in real time',
            accent: SDESColors.violet,
          ),
          const SizedBox(height: 18),
          _ValueHighlightRow(
            icon: Icons.auto_awesome_rounded,
            title: 'Zero-API 5-LLM Planner',
            subtitle: 'ChatGPT, Gemini, Grok, Claude & Kimi built in',
            accent: SDESColors.cyan,
          ),
          const SizedBox(height: 18),
          _ValueHighlightRow(
            icon: Icons.verified_user_rounded,
            title: 'Whitelist-First Shield',
            subtitle: 'Only your chosen study tools stay unlocked',
            accent: SDESColors.emerald,
          ),
          const SizedBox(height: 44),
          Text(
            'Welcome to\nSDES!',
            textAlign: TextAlign.center,
            style: SDESFonts.display(
              size: 36,
              weight: FontWeight.w900,
              color: SDESColors.ink,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Strict Discipline Enforcement System.\nMore deep work, zero mindless scrolling.',
            textAlign: TextAlign.center,
            style: SDESFonts.body(
              size: 15.5,
              weight: FontWeight.w500,
              color: SDESColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep2ShieldPreview() {
    final mobileOnly = !_useLaptop;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 10, 24, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Choose your\nSDES devices.',
            style: SDESFonts.display(
              size: 32,
              weight: FontWeight.w900,
              color: SDESColors.ink,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Pick Mobile Only for zero laptop constraints, or add Laptop & Browser Extension for cross-device lock. You can change this anytime in More.',
            style: SDESFonts.body(size: 13, color: SDESColors.textSecondary, height: 1.4),
          ),
          const SizedBox(height: 14),

          // Quick Preset Toggle
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: SDESColors.cardBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _useLaptop = false;
                      _useExtension = false;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: mobileOnly ? SDESColors.ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Mobile Only',
                          style: SDESFonts.body(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: mobileOnly ? Colors.white : SDESColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _useLaptop = true;
                      _useExtension = true;
                    }),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: !mobileOnly ? SDESColors.ink : Colors.transparent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Center(
                        child: Text(
                          'Mobile + Laptop + Web',
                          style: SDESFonts.body(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: !mobileOnly ? Colors.white : SDESColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 1. Mobile (Always Active)
          _SelectableDeviceCard(
            icon: Icons.smartphone_rounded,
            title: 'Mobile (Android • iOS)',
            subtitle: 'App Shield, Focus Timer & Free 5-LLM AI Coach on this phone',
            selected: true,
            lockedOn: true,
            accent: SDESColors.emerald,
            badge: 'INCLUDED',
            onTap: () {},
          ),
          const SizedBox(height: 10),

          // 2. Laptop (Toggleable)
          _SelectableDeviceCard(
            icon: Icons.laptop_mac_rounded,
            title: 'Laptop (Windows • Linux • macOS)',
            subtitle: 'Sync schedules & lock phone automatically during laptop deep work',
            selected: _useLaptop,
            accent: SDESColors.violet,
            badge: _useLaptop ? 'SELECTED' : 'OPTIONAL',
            onTap: () => setState(() {
              _useLaptop = !_useLaptop;
              if (!_useLaptop) _useExtension = false;
            }),
          ),
          const SizedBox(height: 10),

          // 3. Laptop Browser Extension (Toggleable)
          _SelectableDeviceCard(
            icon: Icons.extension_rounded,
            title: 'Laptop Browser Extension',
            subtitle: 'Chrome • Edge • Firefox guard for distracting sites, Shorts & Reels',
            selected: _useExtension,
            accent: SDESColors.cyan,
            badge: _useExtension ? 'SELECTED' : 'OPTIONAL',
            onTap: () => setState(() {
              _useExtension = !_useExtension;
              if (_useExtension) _useLaptop = true;
            }),
          ),
          const SizedBox(height: 14),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: mobileOnly ? const Color(0xFFF0FDF4) : const Color(0xFFF5F3FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: mobileOnly ? const Color(0xFFBBF7D0) : SDESColors.violet.withOpacity(0.28),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  mobileOnly ? Icons.check_circle_rounded : Icons.sync_rounded,
                  size: 17,
                  color: mobileOnly ? SDESColors.emerald : SDESColors.violet,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    mobileOnly
                        ? 'Mobile-Only Mode active: zero laptop pairing gates, full AI planner & native phone app blocking.'
                        : 'Multi-Device Mode active: pair via Wi-Fi LAN or Same-Gmail Cloud Sync anytime.',
                    style: SDESFonts.body(
                      size: 11.5,
                      weight: FontWeight.w600,
                      color: mobileOnly ? SDESColors.emerald : SDESColors.violet,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep3SyncAndAiPreview() {
    final scannedCount = context.watch<SettingsProvider>().installedApps.length;
    final mobileOnly = !_useLaptop;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 14, 24, 8),
      child: Column(
        children: [
          Text(
            mobileOnly ? 'Plan with AI.\nFocus Anywhere.' : 'Plan with AI.\nSync Everywhere.',
            textAlign: TextAlign.center,
            style: SDESFonts.display(
              size: 32,
              weight: FontWeight.w900,
              color: SDESColors.ink,
              height: 1.12,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            mobileOnly
                ? 'SDES catalogs your phone apps so your chosen LLM builds a custom schedule and shields distractions automatically.'
                : 'SDES reads both your laptop and phone apps so your chosen LLM builds an exact whitelist schedule.',
            textAlign: TextAlign.center,
            style: SDESFonts.body(size: 14, color: SDESColors.textSecondary, height: 1.45),
          ),
          const Spacer(),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (mobileOnly)
                _FloatingWhitePill(
                    icon: Icons.smartphone_rounded, label: 'Mobile Solo', color: SDESColors.cyan)
              else ...[
                _FloatingWhitePill(icon: Icons.wifi_rounded, label: 'Wi-Fi LAN Sync', color: SDESColors.cyan),
                _FloatingWhitePill(
                    icon: Icons.cloud_done_rounded, label: 'Cloud Account', color: SDESColors.violet),
              ],
              _FloatingWhitePill(
                  icon: Icons.auto_awesome_rounded, label: '5 Free LLMs', color: SDESColors.emerald),
            ],
          ),
          const SizedBox(height: 16),
          // Crisp bright dashboard preview card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: const Color(0xFFBBF7D0), width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFECFDF5),
                        border: Border.all(color: SDESColors.emeraldBright, width: 5),
                      ),
                      child: const Center(
                        child: Icon(Icons.bolt_rounded, color: SDESColors.emeraldBright, size: 30),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '90m Deep Focus',
                            style: SDESFonts.display(
                              size: 22,
                              weight: FontWeight.w900,
                              color: SDESColors.emeraldBright,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Chrome + VS Code allowed • Phone shielded',
                            style: SDESFonts.body(size: 12, color: SDESColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.apps_rounded, size: 16, color: SDESColors.cyan),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          scannedCount > 0
                              ? '$scannedCount installed phone apps ready for AI whitelist'
                              : 'Cataloging installed apps silently in background…',
                          style: SDESFonts.body(
                            size: 12,
                            weight: FontWeight.w600,
                            color: SDESColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
        ],
      ),
    );
  }

  Widget _buildStep4Personalize() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(26, 20, 26, 16),
      child: Column(
        children: [
          Text(
            'Make SDES yours',
            textAlign: TextAlign.center,
            style: SDESFonts.display(
              size: 32,
              weight: FontWeight.w900,
              color: SDESColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Set your name and main focus goal. You can link your laptop over Wi-Fi LAN or Cloud Login right away.',
            textAlign: TextAlign.center,
            style: SDESFonts.body(size: 14, color: SDESColors.textSecondary, height: 1.45),
          ),
          const SizedBox(height: 28),
          GlassCard(
            padding: const EdgeInsets.all(20),
            borderRadius: 26,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'YOUR NAME',
                  style: SDESFonts.mono(size: 10.5, weight: FontWeight.w700, color: SDESColors.textMuted),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameCtrl,
                  textCapitalization: TextCapitalization.words,
                  style: SDESFonts.body(size: 15, weight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Ravi',
                    prefixIcon: Icon(Icons.person_outline_rounded, size: 19),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'CURRENT MAIN GOAL (OPTIONAL)',
                  style: SDESFonts.mono(size: 10.5, weight: FontWeight.w700, color: SDESColors.textMuted),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _goalCtrl,
                  style: SDESFonts.body(size: 14.5, weight: FontWeight.w500),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Python, Gen AI, Core Java',
                    prefixIcon: Icon(Icons.flag_outlined, size: 19),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.8),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.verified_outlined, color: SDESColors.emerald, size: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'No permission spam here — SDES only asks for Android shield permissions when you activate blocking.',
                    style: SDESFonts.body(size: 12, color: SDESColors.textSecondary, height: 1.4),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ValueHighlightRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;

  const _ValueHighlightRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.88),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: SDESFonts.display(size: 15.5, weight: FontWeight.w800, color: SDESColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: SDESFonts.body(size: 12.5, color: SDESColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingWhitePill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _FloatingWhitePill({required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 6),
          Text(label, style: SDESFonts.body(size: 12, weight: FontWeight.w700, color: SDESColors.ink)),
        ],
      ),
    );
  }
}

/// Crisp rounded white bottom sheet for Firebase Cloud Sign-In / Sign-Up.
class _CloudSignInBottomSheet extends StatefulWidget {
  final String initialName;
  final VoidCallback onSignedIn;
  final VoidCallback onContinueLocally;

  const _CloudSignInBottomSheet({
    required this.initialName,
    required this.onSignedIn,
    required this.onContinueLocally,
  });

  @override
  State<_CloudSignInBottomSheet> createState() => _CloudSignInBottomSheetState();
}

class _CloudSignInBottomSheetState extends State<_CloudSignInBottomSheet> {
  bool _isSignUp = true;
  bool _obscure = true;
  late final TextEditingController _nameCtrl;
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit(CloudAuthProvider cloud) async {
    final email = _emailCtrl.text.trim();
    final pass = _passCtrl.text;
    if (email.isEmpty || pass.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your Gmail/email and a password (min 6 characters).')),
      );
      return;
    }

    final ok = _isSignUp
        ? await cloud.signUpWithEmail(
            email: email,
            password: pass,
            displayName: _nameCtrl.text.trim(),
          )
        : await cloud.signInWithEmail(email: email, password: pass);

    if (ok && mounted) {
      widget.onSignedIn();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Consumer<CloudAuthProvider>(
      builder: (context, cloud, _) {
        return Container(
          padding: EdgeInsets.fromLTRB(26, 14, 26, 26 + bottomInset),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                const SizedBox(height: 22),
                RichText(
                  text: TextSpan(
                    style: SDESFonts.display(size: 24, weight: FontWeight.w900, color: SDESColors.ink),
                    children: const [
                      TextSpan(text: 'Welcome to '),
                      TextSpan(text: 'SDES', style: TextStyle(color: SDESColors.violet)),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  cloud.isConfigured
                      ? 'Use the same email on Laptop & Phone to auto-sync.'
                      : 'Add your Firebase keys in sdes_firebase_config.json to activate Cloud Sync, or continue locally now.',
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(size: 13, color: SDESColors.textMuted),
                ),
                const SizedBox(height: 20),
                if (cloud.isConfigured) ...[
                  if (_isSignUp)
                    TextField(
                      controller: _nameCtrl,
                      textAlign: TextAlign.center,
                      decoration: const InputDecoration(
                        hintText: 'Your Name',
                        filled: false,
                        border: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                        enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                        focusedBorder:
                            UnderlineInputBorder(borderSide: BorderSide(color: SDESColors.ink, width: 1.5)),
                      ),
                    ),
                  if (_isSignUp) const SizedBox(height: 12),
                  TextField(
                    controller: _emailCtrl,
                    textAlign: TextAlign.center,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      hintText: 'Your Gmail / Email',
                      filled: false,
                      border: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                      focusedBorder:
                          UnderlineInputBorder(borderSide: BorderSide(color: SDESColors.ink, width: 1.5)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _passCtrl,
                    textAlign: TextAlign.center,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      hintText: _isSignUp ? 'Create a Password' : 'Password',
                      filled: false,
                      border: const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                      enabledBorder:
                          const UnderlineInputBorder(borderSide: BorderSide(color: Color(0xFFE2E8F0))),
                      focusedBorder: const UnderlineInputBorder(
                          borderSide: BorderSide(color: SDESColors.ink, width: 1.5)),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                            size: 19),
                        onPressed: () => setState(() => _obscure = !_obscure),
                      ),
                    ),
                  ),
                  if (cloud.error != null) ...[
                    const SizedBox(height: 10),
                    Text(cloud.error!, style: SDESFonts.body(size: 12, color: SDESColors.crimson)),
                  ],
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: SDESButton(
                      label: cloud.authLoading ? 'Connecting…' : (_isSignUp ? 'Create Account' : 'Sign In'),
                      onTap: cloud.authLoading ? null : () => _submit(cloud),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GestureDetector(
                    onTap: () => setState(() => _isSignUp = !_isSignUp),
                    child: Text(
                      _isSignUp ? 'Already have an account? Sign in' : 'Need a new SDES account? Create one',
                      style: SDESFonts.body(
                        size: 13.5,
                        weight: FontWeight.w700,
                        color: SDESColors.violet,
                      ),
                    ),
                  ),
                ] else ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: SDESColors.cardBorder),
                    ),
                    child: Text(
                      SDESFirebaseConfigStore.masterConfigHintPath,
                      textAlign: TextAlign.center,
                      style: SDESFonts.mono(size: 11, color: SDESColors.cyan),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: SDESButton(
                      label: 'Enter SDES Locally (Wi-Fi LAN Ready)',
                      onTap: widget.onContinueLocally,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SelectableDeviceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final bool lockedOn;
  final Color accent;
  final String badge;
  final VoidCallback onTap;

  const _SelectableDeviceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    this.lockedOn = false,
    required this.accent,
    required this.badge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: lockedOn ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? accent : SDESColors.cardBorder,
            width: selected ? 1.8 : 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: (selected ? accent : const Color(0xFF0F172A)).withOpacity(selected ? 0.12 : 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: selected ? accent.withOpacity(0.14) : const Color(0xFFF3F1FA),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                icon,
                color: selected ? accent : SDESColors.textMuted,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: SDESFonts.display(
                            size: 14.5,
                            weight: FontWeight.w800,
                            color: SDESColors.ink,
                          ),
                        ),
                      ),
                      SDESBadge(
                        text: badge,
                        color: selected ? accent : SDESColors.textMuted,
                        fontSize: 8.5,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: SDESFonts.body(size: 11.5, color: SDESColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: selected ? accent : SDESColors.textMuted,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
