import '../widgets/reward_art.dart';
import 'coin_shop.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/cloud_auth_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/tutorial_provider.dart';
import '../tutorials/mobile_tutorials.dart';
import '../widgets/tutorial_hub_sheet.dart';
import 'reminders_screen.dart';
import 'alarm_config_screen.dart';
import 'notification_style_screen.dart';
import 'settings_screen.dart';
import 'connection_center_screen.dart';
import 'quick_add_screen.dart';
import 'permissions_setup_screen.dart';
import 'ai_schedule_bridge_sheet.dart';
import 'break_screen.dart';
import 'onboarding_screen.dart';

/// Clean More Hub with Mobile-Only -> Multi-Device upgrade card, Desktop Sync,
/// AI Planner, Shield Permissions, and Settings.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer4<SettingsProvider, AppStateProvider, CloudAuthProvider,
        SystemPermissionsProvider>(
      builder: (context, settings, app, cloud, perms, _) {
        final isMobileOnly = settings.isMobileOnly;
        final desktopConnected = app.isConnected || cloud.isCloudDesktopConnected;
        final tutorial = context.watch<TutorialProvider>();

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            child: SafeArea(
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SDESBadge(
                              text: isMobileOnly ? 'MOBILE-ONLY MODE' : 'MULTI-DEVICE MODE',
                              color: isMobileOnly ? SDESColors.cyan : SDESColors.violet,
                              fontSize: 9,
                            ),
                            const SizedBox(height: 6),
                            Text('More', style: SDESFonts.display(size: 27, weight: FontWeight.w900)),
                            Text(
                              'Devices, shield setup, AI planner & preferences',
                              style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 120),
                    children: [
                      _MenuTile(
                        art:const SdesCoin(size:34),
                        label: 'Ego Coins',
                        subtitle: 'Daily rewards, balance and shop',
                        color: SDESColors.amber,
                        onTap: () => CoinShop.open(context),
                      ),
                      if (defaultTargetPlatform == TargetPlatform.android)
                        _MenuTile(
                          icon: Icons.bolt_rounded,
                          label: 'Ego',
                          subtitle: 'Try Reaper 3D, Astra 3D or four 2D guardians',
                          color: SDESColors.violet,
                          onTap: () async {
                            try {
                              await const MethodChannel('com.sdes.focus/blocker').invokeMethod<void>('openEgo');
                            } on PlatformException {
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Could not open Ego. Try again.')),
                                );
                              }
                            }
                          },
                        ),
                      _MenuTile(
                        icon: Icons.palette_outlined,
                        label: 'Status bar color',
                        subtitle: settings.barName,
                        color: SDESColors.violet,
                        onTap: () => showModalBottomSheet<void>(
                          context: context, showDragHandle:true, useSafeArea:true,
                          builder: (ctx) => SafeArea(child:SingleChildScrollView(
                            padding:const EdgeInsets.fromLTRB(22,0,22,24),
                            child:Consumer<SettingsProvider>(builder: (_,prefs,__) =>
                              Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
                                Text('Status bar color',style:SDESFonts.display()),
                                const SizedBox(height:16),
                                Wrap(spacing:10,runSpacing:8,children:[
                                  for(final color in SettingsProvider.statusBarColors.entries)
                                    ChoiceChip(
                                      label:Text(color.key),
                                      backgroundColor: Color(color.value),
                                      selectedColor:Color(color.value),
                                      labelStyle:SDESFonts.body(size:14,weight:FontWeight.w700,
                                        color:ThemeData.estimateBrightnessForColor(Color(color.value))==Brightness.dark?Colors.white:SDESColors.ink),
                                      showCheckmark:false,
                                      side:BorderSide(width:2,color:prefs.barName==color.key?SDESColors.violetLight:Colors.transparent),
                                      selected:prefs.barName==color.key,
                                      onSelected:(_)=>prefs.setStatusBar(color.key),
                                    ),
                                ]),
                                const SizedBox(height:18),
                                FilledButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Done')),
                              ])),
                          )),
                        ),
                      ),
                      // ── Device Ecosystem Card (Upgrade to Desktop or Manage Sync) ──
                      if (isMobileOnly) ...[
                        GlassCard(
                          key: tutorial.keyFor('more_ecosystem_card'),
                          margin: const EdgeInsets.only(bottom: 16),
                          padding: const EdgeInsets.all(18),
                          borderRadius: 22,
                          borderColor: SDESColors.violet.withOpacity(0.35),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 44,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      gradient: SDESColors.violetCyanGradient,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: const Icon(Icons.devices_rounded,
                                        color: Colors.white, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Add Laptop & Browser Extension',
                                          style: SDESFonts.display(size: 16, weight: FontWeight.w800),
                                        ),
                                        Text(
                                          'Currently in Mobile-Only Mode (no laptop constraints)',
                                          style: SDESFonts.body(size: 11.5, color: SDESColors.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Want SDES on your Windows/Linux/macOS laptop and Chrome/Edge/Firefox browser too? Switch anytime to unlock two-way sync and cross-device lock.',
                                style: SDESFonts.body(
                                    size: 12.5, color: SDESColors.textSecondary, height: 1.45),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                width: double.infinity,
                                child: SDESButton(
                                  label: 'Enable Laptop & Extension Sync',
                                  icon: Icons.laptop_mac_rounded,
                                  isSmall: true,
                                  onTap: () async {
                                    await settings.setDeviceScope(
                                      useDesktop: true,
                                      useExtension: true,
                                    );
                                    if (!context.mounted) return;
                                    _push(context, const ConnectionCenterScreen());
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                      ] else ...[
                        const _SectionHeader(title: 'CONNECTED ECOSYSTEM'),
                        _MenuTile(
                          key: tutorial.keyFor('more_ecosystem_card'),
                          icon: Icons.devices_rounded,
                          label: 'Desktop Sync & Cloud Login',
                          subtitle: app.isConnected
                              ? 'LAN Connected to ${app.desktopName} (${app.serverIp})'
                              : (cloud.isCloudDesktopConnected
                                  ? 'Cloud Verified with ${cloud.connectedDesktop!.deviceName}'
                                  : (cloud.isSignedIn
                                      ? 'Signed in as ${cloud.user!.email} • Pair LAN or wait for PC'
                                      : 'Option 1: Wi-Fi LAN QR  •  Option 2: Same-Gmail Cloud')),
                          color: desktopConnected ? SDESColors.emerald : SDESColors.violet,
                          trailingBadge: app.isConnected
                              ? 'LAN'
                              : (cloud.isCloudDesktopConnected ? 'CLOUD' : 'PAIR'),
                          onTap: () => _push(context, const ConnectionCenterScreen()),
                        ),
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          borderRadius: 16,
                          child: Row(
                            children: [
                              const Icon(Icons.smartphone_rounded,
                                  size: 18, color: SDESColors.cyan),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Using phone without laptop? Switch to Mobile-Only Mode anytime.',
                                  style: SDESFonts.body(size: 11.5, color: SDESColors.textSecondary),
                                ),
                              ),
                              TextButton(
                                onPressed: () async {
                                  await settings.setDeviceScope(
                                    useDesktop: false,
                                    useExtension: false,
                                  );
                                  app.stopLiveSync();
                                },
                                child: Text(
                                  'Mobile Only',
                                  style: SDESFonts.body(
                                    size: 12,
                                    weight: FontWeight.w700,
                                    color: SDESColors.violet,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const _SectionHeader(title: 'PLANNING & SHIELD'),
                      _MenuTile(
                        icon: Icons.verified_user_rounded,
                        label: 'Shield Permissions',
                        subtitle: perms.blockingReady
                            ? 'Usage Access & Display Over Apps ready — blocking active'
                            : 'Required: allow Usage Access & Display Over Apps (2 taps)',
                        color: perms.blockingReady ? SDESColors.emerald : SDESColors.crimson,
                        trailingBadge: perms.blockingReady ? 'READY' : 'FIX',
                        onTap: () => _push(context, const PermissionsSetupScreen()),
                      ),
                      _MenuTile(
                        icon: Icons.auto_awesome_rounded,
                        label: 'Generate Schedule with AI',
                        subtitle: isMobileOnly
                            ? 'Mobile-Only AI Coach (ChatGPT, Gemini, Grok, Claude, Kimi)'
                            : 'Cross-Device AI Coach (ChatGPT, Gemini, Grok, Claude, Kimi)',
                        color: SDESColors.cyan,
                        onTap: () => AiScheduleBridgeSheet.open(context),
                      ),
                      _MenuTile(
                        icon: Icons.flash_on_rounded,
                        label: 'Quick Add Block',
                        subtitle: 'Create an instant focus block in seconds',
                        color: SDESColors.amber,
                        onTap: () => _push(context, const QuickAddScreen()),
                      ),
                      const SizedBox(height: 12),

                      const _SectionHeader(title: 'ALERTS & RECOVERY'),
                      _MenuTile(
                        key: tutorial.keyFor('more_alerts_section'),
                        icon: Icons.notifications_active_rounded,
                        label: 'Reminders',
                        subtitle: 'Manage scheduled reminders & presets',
                        color: SDESColors.cyan,
                        onTap: () => _push(context, const RemindersScreen()),
                      ),
                      _MenuTile(
                        icon: Icons.alarm_rounded,
                        label: 'Alarms & Voice Alerts',
                        subtitle: 'Wake-up schedules & spoken TTS alerts',
                        color: SDESColors.amber,
                        onTap: () => _push(context, const AlarmConfigScreen()),
                      ),
                      _MenuTile(
                        icon: Icons.free_breakfast_rounded,
                        label: 'Controlled Break',
                        subtitle: 'Timed recovery before shield resumes',
                        color: SDESColors.emerald,
                        onTap: () => _push(context, const BreakScreen()),
                      ),
                      _MenuTile(
                        icon: Icons.tune_rounded,
                        label: 'Notification Style',
                        subtitle: 'Minimal, detailed, or silent lockscreen alerts',
                        color: SDESColors.violet,
                        onTap: () => _push(context, const NotificationStyleScreen()),
                      ),
                      const SizedBox(height: 12),

                      const _SectionHeader(title: 'PREFERENCES'),
                      _MenuTile(
                        icon: Icons.settings_rounded,
                        label: 'Settings & Profile',
                        subtitle: 'Profile, focus timers, enforcement & feedback',
                        color: SDESColors.textSecondary,
                        onTap: () => _push(context, const SettingsScreen()),
                      ),
                      _MenuTile(
                        key: tutorial.keyFor('more_tutorials_tile'),
                        icon: Icons.explore_rounded,
                        label: 'Guided Tutorials & Tours',
                        subtitle: 'Interactive spotlight walkthroughs & feature tips',
                        color: SDESColors.cyan,
                        trailingBadge: '${tutorial.completedFlows.length}/${kMobileTutorialFlows.length}',
                        onTap: () => TutorialHubSheet.open(context),
                      ),
                      _MenuTile(
                        icon: Icons.tune_rounded,
                        label: 'Change Device Setup / Welcome',
                        subtitle: 'Re-select Mobile, Laptop, or Browser Extension',
                        color: SDESColors.violet,
                        onTap: () => _push(context, const OnboardingScreen()),
                      ),
                      const SizedBox(height: 20),

                      Center(
                        child: Text(
                          'SDES • Strict Discipline Enforcement System',
                          style: SDESFonts.mono(size: 10, color: SDESColors.textMuted),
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
      },
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 2),
      child: Text(
        title,
        style: SDESFonts.mono(
            size: 10, weight: FontWeight.w700, color: SDESColors.textMuted, letterSpacing: 1.5),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final Widget? art;
  final IconData? icon;
  final String label;
  final String subtitle;
  final Color color;
  final String? trailingBadge;
  final VoidCallback onTap;

  const _MenuTile({
    super.key,
    this.art,
    this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    this.trailingBadge,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.13),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withOpacity(0.28)),
            ),
            child: art == null ? Icon(icon, size: 20, color: color) : Center(child:art),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: SDESFonts.body(size: 14, weight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: SDESFonts.body(size: 11.5, color: SDESColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailingBadge != null) ...[
            SDESBadge(text: trailingBadge!, color: color, fontSize: 9),
            const SizedBox(width: 6),
          ],
          const Icon(Icons.chevron_right_rounded, size: 18, color: SDESColors.textMuted),
        ],
      ),
    );
  }
}
