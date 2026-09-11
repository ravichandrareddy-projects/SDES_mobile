import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/reminder_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'reminders_screen.dart';
import 'alarm_config_screen.dart';
import 'notification_style_screen.dart';
import 'devices_sync_screen.dart';
import 'settings_screen.dart';
import 'connection_center_screen.dart';
import 'quick_add_screen.dart';
import 'app_blocked_screen.dart';
import 'permissions_setup_screen.dart';
import 'today_screen.dart';
import 'schedule_screen.dart';
import 'focus_screen.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return CosmicBackground(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SDESStatusBar(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SDESBadge(text: 'SDES COMPANION', color: SDESColors.violet, fontSize: 9),
                  const SizedBox(height: 6),
                  const Text('All Screens', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 26, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                  const Text('Navigate to any SDES feature', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted)),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _SectionHeader(title: 'SETUP & ACCESS (1-TAP)'),
                  Consumer<SystemPermissionsProvider>(
                    builder: (context, perms, _) => _MenuTile(
                      icon: Icons.verified_user_rounded,
                      label: 'Permissions Setup',
                      subtitle:
                          '${perms.grantedCount}/${perms.totalCount} granted — notification, overlay, blocking',
                      color: perms.coreReady
                          ? SDESColors.emerald
                          : SDESColors.amber,
                      onTap: () => _push(
                          context, const PermissionsSetupScreen()),
                    ),
                  ),
                  _SectionHeader(title: 'PLANNING'),
                  _MenuTile(icon: Icons.add_circle_outline_rounded, label: 'Quick Add', subtitle: 'Add task instantly with AI', color: SDESColors.cyan, onTap: () => _push(context, const QuickAddScreen())),
                  _MenuTile(icon: Icons.auto_awesome_rounded, label: 'Create with AI', subtitle: 'Generate full schedule with AI', color: SDESColors.violet, onTap: () => _push(context, const QuickAddScreen())),
                  const SizedBox(height: 16),
                  _SectionHeader(title: 'ENFORCEMENT'),
                  _MenuTile(icon: Icons.notifications_rounded, label: 'Reminders & Alarms', subtitle: 'Manage all alarms', color: SDESColors.amber, onTap: () => _push(context, const RemindersScreen())),
                  _MenuTile(
                    icon: Icons.text_fields_rounded,
                    label: 'Whats Good',
                    subtitle: 'Send a whats good notification',
                    color: SDESColors.cyan,
                    onTap: () {
                      Provider.of<ReminderProvider>(context, listen: false)
                          .scheduleWhatsGoodNotif();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('🌟 Whats good notification sent!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                  ),
                  _MenuTile(icon: Icons.alarm_rounded, label: 'Alarm Configuration', subtitle: 'Tone, vibration, snooze', color: SDESColors.amber, onTap: () => _push(context, const AlarmConfigScreen())),
                  _MenuTile(icon: Icons.timer_rounded, label: 'Focus Timer', subtitle: 'Start a focus session', color: SDESColors.emerald, onTap: () => _push(context, const FocusScreen())),
                  _MenuTile(icon: Icons.schedule_rounded, label: 'Schedule', subtitle: 'View and manage schedule', color: SDESColors.violet, onTap: () => _push(context, const ScheduleScreen())),
                  _MenuTile(icon: Icons.today_rounded, label: 'Today Execution', subtitle: 'Current task + countdown', color: SDESColors.cyan, onTap: () => _push(context, const TodayScreen())),
                  _MenuTile(icon: Icons.notifications_none_rounded, label: 'Notification Style', subtitle: 'Lockscreen & alerts', color: SDESColors.violet, onTap: () => _push(context, const NotificationStyleScreen())),
                  _MenuTile(icon: Icons.block_rounded, label: 'App Blocked Demo', subtitle: 'Preview block interception', color: SDESColors.crimson, onTap: () => _push(context, const AppBlockedScreen())),
                  const SizedBox(height: 16),
                  _SectionHeader(title: 'SYNC & DEVICES'),
                  _MenuTile(icon: Icons.devices_rounded, label: 'Devices & Sync', subtitle: 'Connect to desktop', color: SDESColors.emerald, onTap: () => _push(context, const DevicesSyncScreen())),
                  _MenuTile(icon: Icons.qr_code_scanner_rounded, label: 'Connection Center', subtitle: 'QR pairing & PIN', color: SDESColors.cyan, onTap: () => _push(context, const ConnectionCenterScreen())),
                  const SizedBox(height: 16),
                  _SectionHeader(title: 'CONFIGURATION'),
                  _MenuTile(icon: Icons.settings_rounded, label: 'Settings & Permissions', subtitle: 'All app settings', color: SDESColors.textSecondary, onTap: () => _push(context, const SettingsScreen())),
                  const SizedBox(height: 24),
                  // SDES brand footer
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SDESColors.violetCyanGradient,
                            boxShadow: [BoxShadow(color: SDESColors.violet.withOpacity(0.4), blurRadius: 16)],
                          ),
                          child: const Center(child: Text('S', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 22, fontWeight: FontWeight.w900, color: Colors.white))),
                        ),
                        const SizedBox(height: 8),
                        const Text('SDES v1.0', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted, letterSpacing: 1)),
                        const Text('Structured Daily Execution System', style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textMuted)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 32),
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
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Text(
        title,
        style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, fontWeight: FontWeight.w700, color: SDESColors.textMuted, letterSpacing: 2),
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuTile({required this.icon, required this.label, required this.subtitle, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: SDESColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: SDESColors.borderSlate),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withOpacity(0.25)),
              ),
              child: Icon(icon, size: 20, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 14, fontWeight: FontWeight.w600, color: SDESColors.textPrimary)),
                  Text(subtitle, style: const TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textMuted)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: SDESColors.textMuted),
          ],
        ),
      ),
    );
  }
}
