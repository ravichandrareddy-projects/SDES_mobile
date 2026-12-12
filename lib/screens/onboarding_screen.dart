import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/user_profile_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/app_state.dart';
import 'connection_center_screen.dart';
import 'main_navigation.dart';

/// Streamlined 3-step Liquid Glass onboarding that replaces the old wall of
/// 7–11 upfront settings/permissions.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen>
    with WidgetsBindingObserver {
  final PageController _pager = PageController();
  int _page = 0;

  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _goalCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final profile = context.read<UserProfileProvider>();
      if (profile.name != 'Warrior') _nameCtrl.text = profile.name;
      if (profile.goal.isNotEmpty) _goalCtrl.text = profile.goal;
      context.read<SystemPermissionsProvider>().refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pager.dispose();
    _nameCtrl.dispose();
    _goalCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
    }
  }

  Future<void> _saveProfile() async {
    final profile = context.read<UserProfileProvider>();
    final n = _nameCtrl.text.trim();
    final g = _goalCtrl.text.trim();
    if (n.isNotEmpty) await profile.setName(n);
    if (g.isNotEmpty) await profile.setGoal(g);
  }

  Future<void> _completeOnboarding() async {
    await _saveProfile();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sdes_onboarding_done', true);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        pageBuilder: (_, __, ___) => const MainNavigation(),
        transitionDuration: const Duration(milliseconds: 420),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }

  void _nextPage() async {
    if (_page == 0) await _saveProfile();
    if (_page < 2) {
      _pager.nextPage(
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
      );
    } else {
      await _completeOnboarding();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: CosmicBackground(
        primaryGlowColor: _page == 1
            ? SDESColors.emerald
            : (_page == 2 ? SDESColors.cyan : SDESColors.violet),
        secondaryGlowColor: _page == 2 ? SDESColors.violet : SDESColors.cyan,
        child: SafeArea(
          child: Column(
            children: [
              // Top bar: step pills + skip
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                child: Row(
                  children: [
                    Row(
                      children: List.generate(3, (i) {
                        final active = i == _page;
                        final done = i < _page;
                        return AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          margin: const EdgeInsets.only(right: 6),
                          width: active ? 28 : 10,
                          height: 6,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            gradient: active || done ? SDESColors.violetCyanGradient : null,
                            color: active || done ? null : Colors.white.withOpacity(0.14),
                          ),
                        );
                      }),
                    ),
                    const Spacer(),
                    GestureDetector(
                      onTap: _completeOnboarding,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                        child: Text(
                          'Skip',
                          style: SDESFonts.body(
                            size: 13,
                            weight: FontWeight.w600,
                            color: SDESColors.textMuted,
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
                    _buildWelcomeStep(),
                    _buildEssentialShieldStep(),
                    _buildDesktopPairStep(),
                  ],
                ),
              ),

              // Bottom CTA
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Row(
                  children: [
                    if (_page > 0) ...[
                      GlassIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        size: 52,
                        iconSize: 18,
                        onTap: () => _pager.previousPage(
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: SDESButton(
                        label: _page == 2 ? 'ENTER SDES' : 'CONTINUE',
                        icon: _page == 2
                            ? Icons.rocket_launch_rounded
                            : Icons.arrow_forward_rounded,
                        onTap: _nextPage,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SDESBadge(text: 'STEP 1 OF 3 • WELCOME', color: SDESColors.cyanLight),
          const SizedBox(height: 14),
          Text(
            'Lock in your daily execution.',
            style: SDESFonts.display(size: 30, weight: FontWeight.w800, height: 1.12),
          ),
          const SizedBox(height: 8),
          Text(
            'SDES pairs with your laptop and guards your phone against distracting apps during focus blocks.',
            style: SDESFonts.body(size: 14, color: SDESColors.textMuted, height: 1.45),
          ),
          const SizedBox(height: 24),
          GlassCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WHAT SHOULD WE CALL YOU?',
                  style: SDESFonts.mono(size: 10, color: SDESColors.cyanLight, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameCtrl,
                  style: SDESFonts.body(size: 15, weight: FontWeight.w600),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Ravi, Alex…',
                    prefixIcon: Icon(Icons.person_outline_rounded, color: SDESColors.textMuted, size: 19),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'PRIMARY GOAL (OPTIONAL)',
                  style: SDESFonts.mono(size: 10, color: SDESColors.violetLight, letterSpacing: 1.2),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _goalCtrl,
                  style: SDESFonts.body(size: 14),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Master Python & GenAI 4 hrs/day',
                    prefixIcon: Icon(Icons.flag_outlined, color: SDESColors.textMuted, size: 19),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GlassCard(
            padding: const EdgeInsets.all(16),
            borderColor: SDESColors.cyan.withOpacity(0.28),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: SDESColors.violetCyanGradient,
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Zero-API AI Schedule Builder',
                          style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        'Use ChatGPT, Gemini, Grok, Claude, or Kimi free inside SDES to build strict focus plans.',
                        style: SDESFonts.body(size: 11, color: SDESColors.textMuted, height: 1.35),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEssentialShieldStep() {
    return Consumer2<SystemPermissionsProvider, ReminderProvider>(
      builder: (context, perms, reminders, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SDESBadge(text: 'STEP 2 OF 3 • ESSENTIAL SHIELD', color: SDESColors.emerald),
              const SizedBox(height: 14),
              Text(
                'Enable only the essentials.',
                style: SDESFonts.display(size: 28, weight: FontWeight.w800, height: 1.12),
              ),
              const SizedBox(height: 8),
              Text(
                'Just 3 quick permissions power app blocking and focus alerts. Extra system tweaks stay tucked away in Settings.',
                style: SDESFonts.body(size: 13, color: SDESColors.textMuted, height: 1.45),
              ),
              const SizedBox(height: 20),
              _essentialTile(
                icon: Icons.accessibility_new_rounded,
                color: SDESColors.emerald,
                title: 'App Blocking Service',
                subtitle: 'Detects distracting apps opening during focus.',
                granted: perms.accessibility,
                onTap: () async {
                  await perms.openAccessibility();
                  await Future.delayed(const Duration(milliseconds: 700));
                  await perms.refresh();
                },
              ),
              const SizedBox(height: 12),
              _essentialTile(
                icon: Icons.layers_rounded,
                color: SDESColors.violetLight,
                title: 'Block Overlay',
                subtitle: 'Shows the curved Shield screen over blocked apps.',
                granted: perms.overlay,
                onTap: () async {
                  await perms.openOverlay();
                  await Future.delayed(const Duration(milliseconds: 700));
                  await perms.refresh();
                },
              ),
              const SizedBox(height: 12),
              _essentialTile(
                icon: Icons.notifications_active_rounded,
                color: SDESColors.cyanLight,
                title: 'Focus Alerts & Timers',
                subtitle: 'Notifies you when sessions start or finish.',
                granted: reminders.notificationsGranted,
                onTap: () => reminders.requestPostNotifications(),
              ),
              const SizedBox(height: 14),
              Text(
                'You can enable these now or anytime later from Settings → Permissions.',
                style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _essentialTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool granted,
    required VoidCallback onTap,
  }) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      borderColor: granted ? SDESColors.emerald.withOpacity(0.5) : SDESColors.glassRim,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: color.withOpacity(0.16),
              border: Border.all(color: color.withOpacity(0.38)),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SDESFonts.body(size: 14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(subtitle, style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          granted
              ? const SDESBadge(text: 'READY', color: SDESColors.emerald, fontSize: 9)
              : SDESButton(
                  label: 'Enable',
                  isSmall: true,
                  isOutlined: true,
                  gradient: [color, color],
                  onTap: onTap,
                ),
        ],
      ),
    );
  }

  Widget _buildDesktopPairStep() {
    return Consumer<AppStateProvider>(
      builder: (context, app, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SDESBadge(text: 'STEP 3 OF 3 • DESKTOP SYNC', color: SDESColors.violetLight),
              const SizedBox(height: 14),
              Text(
                'Pair with SDES Desktop.',
                style: SDESFonts.display(size: 28, weight: FontWeight.w800, height: 1.12),
              ),
              const SizedBox(height: 8),
              Text(
                'Scan the QR code on your Windows or Linux laptop to sync schedules, strict laptop-only phone lockdown, and live focus scores.',
                style: SDESFonts.body(size: 13, color: SDESColors.textMuted, height: 1.45),
              ),
              const SizedBox(height: 24),
              GlassCard(
                padding: const EdgeInsets.all(22),
                borderColor: app.isConnected
                    ? SDESColors.emerald.withOpacity(0.55)
                    : SDESColors.cyan.withOpacity(0.32),
                glowColor: app.isConnected ? SDESColors.emerald : SDESColors.cyan,
                child: Column(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          colors: app.isConnected
                              ? [SDESColors.emerald, SDESColors.cyan]
                              : [SDESColors.cyan, SDESColors.violet],
                        ),
                      ),
                      child: Icon(
                        app.isConnected ? Icons.link_rounded : Icons.qr_code_scanner_rounded,
                        color: Colors.white,
                        size: 34,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      app.isConnected
                          ? 'Connected to ${app.desktopName}'
                          : 'Same Wi-Fi • Instant LAN Sync',
                      style: SDESFonts.display(size: 18, weight: FontWeight.w700),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      app.isConnected
                          ? 'Live heartbeat active on ${app.serverIp}'
                          : 'Open SDES Desktop → Mobile Companion → Scan QR or enter IP + Token.',
                      style: SDESFonts.body(size: 12, color: SDESColors.textMuted, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 18),
                    SDESButton(
                      label: app.isConnected ? 'MANAGE CONNECTION' : 'SCAN DESKTOP QR / PAIR',
                      icon: Icons.qr_code_2_rounded,
                      isOutlined: app.isConnected,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ConnectionCenterScreen()),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  'No laptop nearby? Tap ENTER SDES below to use standalone.',
                  style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
