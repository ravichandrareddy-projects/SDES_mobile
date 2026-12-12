import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/system_permissions.dart';
import 'main_navigation.dart';

/// Clean, Liquid Glass permissions manager separated into:
/// - Essential Shield (3 core permissions)
/// - Advanced Protection (4 optional hardening permissions, collapsible)
class PermissionsSetupScreen extends StatefulWidget {
  final bool isStartupGate;
  const PermissionsSetupScreen({super.key, this.isStartupGate = false});

  @override
  State<PermissionsSetupScreen> createState() => _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends State<PermissionsSetupScreen>
    with WidgetsBindingObserver {
  bool _showAdvanced = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<SystemPermissionsProvider>().refresh();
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

  Future<void> _openAndRefresh(Future<void> Function() open) async {
    await open();
    await Future.delayed(const Duration(milliseconds: 750));
    if (!mounted) return;
    await context.read<SystemPermissionsProvider>().refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer2<SystemPermissionsProvider, ReminderProvider>(
      builder: (context, p, reminders, _) {
        final essentialCount =
            (p.accessibility ? 1 : 0) + (p.overlay ? 1 : 0) + (reminders.notificationsGranted ? 1 : 0);
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: p.blockingReady ? SDESColors.emerald : SDESColors.violet,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            if (!widget.isStartupGate) ...[
                              GlassIconButton(
                                icon: Icons.arrow_back_ios_new_rounded,
                                onTap: () => Navigator.pop(context),
                              ),
                              const SizedBox(width: 12),
                            ],
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Shield Permissions',
                                    style: SDESFonts.display(size: 21, weight: FontWeight.w800),
                                  ),
                                  Text(
                                    '1 tap each — auto-refreshes when you return',
                                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                  ),
                                ],
                              ),
                            ),
                            SDESBadge(
                              text: '$essentialCount/3 CORE',
                              color: p.blockingReady ? SDESColors.emerald : SDESColors.amber,
                              fontSize: 9,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (essentialCount / 3).clamp(0.0, 1.0),
                            minHeight: 6,
                            backgroundColor: Colors.white.withOpacity(0.10),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              p.blockingReady ? SDESColors.emerald : SDESColors.cyanLight,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(20, 2, 20, 32),
                      children: [
                        Text(
                          'ESSENTIAL SHIELD (3)',
                          style: SDESFonts.mono(size: 10, color: SDESColors.cyanLight, letterSpacing: 1.5),
                        ),
                        const SizedBox(height: 10),
                        _permTile(
                          icon: Icons.accessibility_new_rounded,
                          color: SDESColors.emerald,
                          title: 'Accessibility (App Blocking)',
                          subtitle: 'Detects blocked apps opening and raises the Shield instantly.',
                          granted: p.accessibility,
                          loading: p.loading,
                          onEnable: () => _openAndRefresh(p.openAccessibility),
                        ),
                        _permTile(
                          icon: Icons.layers_rounded,
                          color: SDESColors.violetLight,
                          title: 'Display Over Other Apps',
                          subtitle: 'Draws the curved Shield overlay on top of distracting apps.',
                          granted: p.overlay,
                          loading: p.loading,
                          onEnable: () => _openAndRefresh(p.openOverlay),
                        ),
                        _permTile(
                          icon: Icons.notifications_active_rounded,
                          color: SDESColors.cyanLight,
                          title: 'Post Notifications',
                          subtitle: 'Shows active focus countdowns, reminders, and schedule alerts.',
                          granted: reminders.notificationsGranted,
                          loading: false,
                          onEnable: () async {
                            final ok = await reminders.requestPostNotifications();
                            if (!ok) {
                              await SystemPermissions.openAppSettings();
                            }
                          },
                        ),
                        const SizedBox(height: 14),

                        // Collapsible Advanced Protection
                        GlassCard(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          onTap: () => setState(() => _showAdvanced = !_showAdvanced),
                          child: Row(
                            children: [
                              const Icon(Icons.tune_rounded, size: 18, color: SDESColors.textSecondary),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Advanced Protection (Optional)',
                                        style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
                                    Text(
                                      'Battery unrestricted, exact alarms, usage stats, device admin',
                                      style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                _showAdvanced
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: SDESColors.textMuted,
                              ),
                            ],
                          ),
                        ),
                        if (_showAdvanced) ...[
                          const SizedBox(height: 10),
                          _permTile(
                            icon: Icons.battery_charging_full_rounded,
                            color: SDESColors.amber,
                            title: 'Battery Unrestricted',
                            subtitle: 'Keeps background enforcement and alarms alive overnight.',
                            granted: p.battery,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openBattery),
                            optional: true,
                          ),
                          _permTile(
                            icon: Icons.alarm_rounded,
                            color: SDESColors.rose,
                            title: 'Exact Alarms',
                            subtitle: 'Fires scheduled blocks at the exact minute (Android 12+).',
                            granted: p.exactAlarm,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openExactAlarm),
                            optional: true,
                          ),
                          _permTile(
                            icon: Icons.query_stats_rounded,
                            color: SDESColors.cyanLight,
                            title: 'Usage Access',
                            subtitle: 'Measures app time for discipline insights.',
                            granted: p.usage,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openUsage),
                            optional: true,
                          ),
                          _permTile(
                            icon: Icons.admin_panel_settings_rounded,
                            color: SDESColors.violetLight,
                            title: 'Device Admin',
                            subtitle: 'Extra anti-bypass protection during hardcore focus.',
                            granted: p.deviceAdmin,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openDeviceAdmin),
                            optional: true,
                          ),
                          _permTile(
                            icon: Icons.notifications_off_rounded,
                            color: SDESColors.textSecondary,
                            title: 'Notification Access',
                            subtitle: 'Allows silencing distracting notifications during focus.',
                            granted: p.notification,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openNotification),
                            optional: true,
                          ),
                        ],
                        const SizedBox(height: 20),
                        SDESButton(
                          label: widget.isStartupGate ? 'CONTINUE INTO SDES' : 'DONE',
                          icon: Icons.check_circle_rounded,
                          onTap: () {
                            if (widget.isStartupGate) {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (_) => const MainNavigation()),
                              );
                            } else {
                              Navigator.pop(context);
                            }
                          },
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

  Widget _permTile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required bool granted,
    required bool loading,
    required VoidCallback onEnable,
    bool optional = false,
  }) {
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      borderColor: granted ? SDESColors.emerald.withOpacity(0.45) : SDESColors.glassRim,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Icon(icon, size: 21, color: color),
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
                        style: SDESFonts.body(size: 14, weight: FontWeight.w700),
                      ),
                    ),
                    SDESBadge(
                      text: granted ? 'GRANTED' : (optional ? 'OPTIONAL' : 'CORE'),
                      color: granted
                          ? SDESColors.emerald
                          : (optional ? SDESColors.textMuted : SDESColors.amber),
                      fontSize: 8,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                const SizedBox(height: 10),
                if (granted)
                  Row(
                    children: [
                      const Icon(Icons.check_circle_rounded, size: 14, color: SDESColors.emerald),
                      const SizedBox(width: 6),
                      Text(
                        'Enabled and ready',
                        style: SDESFonts.body(size: 11, color: SDESColors.emerald, weight: FontWeight.w600),
                      ),
                    ],
                  )
                else
                  SDESButton(
                    label: loading ? 'CHECKING...' : 'ENABLE (1-TAP)',
                    icon: Icons.open_in_new_rounded,
                    isSmall: true,
                    gradient: [color, color.withOpacity(0.75)],
                    onTap: loading ? null : onEnable,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
