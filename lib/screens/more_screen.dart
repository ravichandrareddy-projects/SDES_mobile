import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/cloud_auth_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'reminders_screen.dart';
import 'alarm_config_screen.dart';
import 'notification_style_screen.dart';
import 'settings_screen.dart';
import 'connection_center_screen.dart';
import 'quick_add_screen.dart';
import 'permissions_setup_screen.dart';
import 'ai_schedule_bridge_sheet.dart';
import 'break_screen.dart';

/// Clean, decluttered Liquid Glass More Hub (no duplicated bottom tabs or debug clutter).
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CosmicBackground(
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SDESBadge(text: 'SDES SYNC & TOOLS', color: SDESColors.violet, fontSize: 9),
                  const SizedBox(height: 6),
                  Text('Sync & Settings', style: SDESFonts.display(size: 26, weight: FontWeight.w800)),
                  Text(
                    'Desktop pairing, cloud login, AI planner & shield setup',
                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 120),
                children: [
                  const _SectionHeader(title: 'AI & DESKTOP SYNC'),
                  _MenuTile(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Generate Schedule with AI',
                    subtitle: 'ChatGPT, Gemini, Grok, Claude & Kimi (Free)',
                    color: SDESColors.cyanLight,
                    onTap: () => AiScheduleBridgeSheet.open(context),
                  ),
                  Consumer2<AppStateProvider, CloudAuthProvider>(
                    builder: (context, app, cloud, _) {
                      final connected = app.isConnected || cloud.isCloudDesktopConnected;
                      return _MenuTile(
                        icon: Icons.devices_rounded,
                        label: 'Desktop Sync & Cloud Login',
                        subtitle: app.isConnected
                            ? 'LAN Connected to ${app.desktopName} (${app.serverIp})'
                            : (cloud.isCloudDesktopConnected
                                ? 'Cloud Verified with ${cloud.connectedDesktop!.deviceName}'
                                : (cloud.isSignedIn
                                    ? 'Signed in as ${cloud.user!.email} • Pair LAN or wait for PC'
                                    : 'Option 1: Wi-Fi LAN QR  •  Option 2: Same-Gmail Cloud')),
                        color: connected ? SDESColors.emerald : SDESColors.violetLight,
                        trailingBadge: app.isConnected
                            ? 'LAN'
                            : (cloud.isCloudDesktopConnected ? 'CLOUD' : 'PAIR'),
                        onTap: () => _push(context, const ConnectionCenterScreen()),
                      );
                    },
                  ),
                  _MenuTile(
                    icon: Icons.flash_on_rounded,
                    label: 'Quick Add Block',
                    subtitle: 'Create an instant focus block in seconds',
                    color: SDESColors.amber,
                    onTap: () => _push(context, const QuickAddScreen()),
                  ),
                  const SizedBox(height: 14),

                  const _SectionHeader(title: 'ALERTS & RECOVERY'),
                  _MenuTile(
                    icon: Icons.notifications_active_rounded,
                    label: 'Reminders',
                    subtitle: 'Manage scheduled reminders & presets',
                    color: SDESColors.cyanLight,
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
                    color: SDESColors.violetLight,
                    onTap: () => _push(context, const NotificationStyleScreen()),
                  ),
                  const SizedBox(height: 14),

                  const _SectionHeader(title: 'SHIELD & SETTINGS'),
                  Consumer<SystemPermissionsProvider>(
                    builder: (context, perms, _) => _MenuTile(
                      icon: Icons.verified_user_rounded,
                      label: 'Shield Permissions',
                      subtitle: perms.blockingReady
                          ? 'Core app blocking & overlay ready'
                          : 'Tap to enable essential Android blocking access',
                      color: perms.blockingReady ? SDESColors.emerald : SDESColors.amber,
                      trailingBadge: perms.blockingReady ? 'READY' : 'SETUP',
                      onTap: () => _push(context, const PermissionsSetupScreen()),
                    ),
                  ),
                  _MenuTile(
                    icon: Icons.settings_rounded,
                    label: 'Settings & Profile',
                    subtitle: 'Profile, focus timers, enforcement & feedback',
                    color: SDESColors.textSecondary,
                    onTap: () => _push(context, const SettingsScreen()),
                  ),
                  const SizedBox(height: 22),

                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SDESColors.violetCyanGradient,
                            border: Border.all(color: Colors.white.withOpacity(0.28)),
                            boxShadow: [
                              BoxShadow(color: SDESColors.violet.withOpacity(0.4), blurRadius: 16),
                            ],
                          ),
                          child: Center(
                            child: Text('S', style: SDESFonts.display(size: 21, color: Colors.white)),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('SDES Android • Liquid Glass',
                            style: SDESFonts.mono(size: 10, color: SDESColors.textMuted)),
                      ],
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
        style: SDESFonts.mono(size: 10, weight: FontWeight.w700, color: SDESColors.textMuted, letterSpacing: 1.6),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final String? trailingBadge;
  final VoidCallback onTap;

  const _MenuTile({
    required this.icon,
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
              color: color.withOpacity(0.16),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withOpacity(0.35)),
            ),
            child: Icon(icon, size: 20, color: color),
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
                  style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (trailingBadge != null) ...[
            SDESBadge(text: trailingBadge!, color: color, fontSize: 8),
            const SizedBox(width: 8),
          ],
          const Icon(Icons.arrow_forward_ios_rounded, size: 13, color: SDESColors.textMuted),
        ],
      ),
    );
  }
}
