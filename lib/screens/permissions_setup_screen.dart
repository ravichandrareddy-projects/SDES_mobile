import 'dart:io';
import 'screen_time_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/system_permissions_provider.dart';

/// Clean 2-Step Shield Permissions screen — requires ONLY Usage Access + Display Over Apps
/// (zero Android 13–17 "Restricted settings" Accessibility friction!).
class PermissionsSetupScreen extends StatefulWidget {
  const PermissionsSetupScreen({super.key});

  @override
  State<PermissionsSetupScreen> createState() => _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends State<PermissionsSetupScreen> with WidgetsBindingObserver {
  bool _showOptional = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<SystemPermissionsProvider>().refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (Platform.isIOS) return const ScreenTimeScreen();
    return Consumer<SystemPermissionsProvider>(
      builder: (context, p, _) {
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        GlassIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Shield Setup',
                                style: SDESFonts.display(size: 22, weight: FontWeight.w900),
                              ),
                              Text(
                                'Only 2 quick Android permissions needed to block apps',
                                style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        SDESBadge(
                          text: p.blockingReady ? 'READY' : '${p.essentialGrantedCount}/2',
                          color: p.blockingReady ? SDESColors.emerald : SDESColors.amber,
                          fontSize: 10,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                      children: [
                        // Status Summary Card
                        GlassCard(
                          padding: const EdgeInsets.all(18),
                          borderColor:
                              (p.blockingReady ? SDESColors.emerald : SDESColors.violet).withOpacity(0.35),
                          child: Row(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: (p.blockingReady ? SDESColors.emerald : SDESColors.violet)
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: Icon(
                                  p.blockingReady ? Icons.verified_user_rounded : Icons.shield_outlined,
                                  color: p.blockingReady ? SDESColors.emerald : SDESColors.violet,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p.blockingReady
                                          ? 'App Blocking is Active & Ready!'
                                          : 'Turn on 2 quick permissions below',
                                      style: SDESFonts.display(size: 16, weight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      p.blockingReady
                                          ? 'SDOES can now detect and lock blocked apps immediately.'
                                          : 'No restricted settings needed — just Usage Access and Display Over Apps.',
                                      style: SDESFonts.body(
                                          size: 12, color: SDESColors.textSecondary, height: 1.35),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        Text(
                          'ESSENTIAL (2 REQUIRED)',
                          style: SDESFonts.mono(
                            size: 10,
                            weight: FontWeight.w700,
                            color: SDESColors.textMuted,
                            letterSpacing: 1.4,
                          ),
                        ),
                        const SizedBox(height: 10),

                        _PermTile(
                          step: '1',
                          icon: Icons.bar_chart_rounded,
                          title: 'Usage Access',
                          subtitle: 'Detects when a blocked app opens on your phone',
                          granted: p.usage,
                          onTap: () async {
                            await p.openUsage();
                          },
                        ),
                        const SizedBox(height: 10),
                        _PermTile(
                          step: '2',
                          icon: Icons.layers_rounded,
                          title: 'Display Over Other Apps',
                          subtitle: 'Shows the full-screen SDOES lock shield instantly',
                          granted: p.overlay,
                          onTap: () async {
                            await p.openOverlay();
                          },
                        ),

                        const SizedBox(height: 22),

                        // Collapsible Optional Reliability Boosts
                        GestureDetector(
                          onTap: () => setState(() => _showOptional = !_showOptional),
                          child: Row(
                            children: [
                              Text(
                                'SCHEDULE & ALERTS',
                                style: SDESFonts.mono(
                                  size: 10,
                                  weight: FontWeight.w700,
                                  color: SDESColors.textMuted,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                _showOptional
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                size: 18,
                                color: SDESColors.textMuted,
                              ),
                            ],
                          ),
                        ),

                        if (_showOptional) ...[
                          const SizedBox(height: 10),
                          _PermTile(
                            step: '+',
                            icon: Icons.battery_charging_full_rounded,
                            title: 'Unrestricted Battery',
                            subtitle: 'Prevents Android from pausing SDOES during long blocks',
                            granted: p.battery,
                            onTap: () => p.openBattery(),
                          ),
                          const SizedBox(height: 10),
                          _PermTile(
                            step: '+',
                            icon: Icons.alarm_rounded,
                            title: 'Exact Alarms',
                            subtitle: 'Auto-starts scheduled focus blocks right on time',
                            granted: p.exactAlarm,
                            onTap: () => p.openExactAlarm(),
                          ),
                          const SizedBox(height: 10),
                          _PermTile(
                            step: '+',
                            icon: Icons.notifications_outlined,
                            title: 'Focus notifications',
                            subtitle: 'Get an alert when focus starts',
                            granted: p.notification,
                            onTap: () => p.openNotification(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: SizedBox(
                      width: double.infinity,
                      child: SDESButton(
                        label: p.blockingReady ? 'All Set — Back to Focus' : 'Refresh Status',
                        onTap: () {
                          if (p.blockingReady) {
                            Navigator.pop(context);
                          } else {
                            p.refresh();
                          }
                        },
                      ),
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
}

class _PermTile extends StatelessWidget {
  final String step;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool granted;
  final VoidCallback onTap;

  const _PermTile({
    required this.step,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.granted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(15),
      borderRadius: 20,
      borderColor: granted ? SDESColors.emerald.withOpacity(0.4) : SDESColors.cardBorder,
      onTap: granted ? null : onTap,
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: (granted ? SDESColors.emerald : SDESColors.violet).withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              granted ? Icons.check_rounded : icon,
              color: granted ? SDESColors.emerald : SDESColors.violet,
              size: 21,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SDESFonts.display(size: 15, weight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(subtitle, style: SDESFonts.body(size: 12, color: SDESColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (granted)
            const SDESBadge(text: 'ON', color: SDESColors.emerald, fontSize: 10)
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: SDESColors.ink,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'Allow',
                style: SDESFonts.body(size: 12, weight: FontWeight.w700, color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
