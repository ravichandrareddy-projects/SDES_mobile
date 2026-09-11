import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/reminder_provider.dart';
import '../services/system_permissions.dart';
import 'main_navigation.dart';

/// Regain-style permission steps: every row is 1-click.
/// Tap ENABLE -> jumps straight to the exact Android settings page,
/// user toggles ON, returns, list auto-refreshes on resume.
/// When [isStartupGate] is true (launched from splash), back is locked
/// (confirm-exit dialog) and CONTINUE routes into the app.
class PermissionsSetupScreen extends StatefulWidget {
  final bool isStartupGate;
  const PermissionsSetupScreen({super.key, this.isStartupGate = false});

  @override
  State<PermissionsSetupScreen> createState() => _PermissionsSetupScreenState();
}

class _PermissionsSetupScreenState extends State<PermissionsSetupScreen>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<SystemPermissionsProvider>(context, listen: false).refresh();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      Provider.of<SystemPermissionsProvider>(context, listen: false).refresh();
    }
  }

  Future<void> _openAndRefresh(Future<void> Function() open) async {
    await open();
    // Give system settings time, then re-check when user comes back.
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    await Provider.of<SystemPermissionsProvider>(context, listen: false)
        .refresh();
  }

  Future<void> _confirmExit() async {
    final exit = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        backgroundColor: SDESColors.surface,
        title: const Text('Permissions required',
            style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontWeight: FontWeight.w700,
                color: SDESColors.textPrimary)),
        content: const Text(
          'SDES cannot protect your focus without these permissions. Grant them to continue, or exit the app.',
          style: TextStyle(
              fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('STAY & ENABLE',
                style: TextStyle(color: SDESColors.emerald)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('EXIT APP',
                style: TextStyle(color: SDESColors.crimson)),
          ),
        ],
      ),
    );
    if (exit == true) SystemNavigator.pop();
  }

  void _continueIntoApp(SystemPermissionsProvider p) {
    if (widget.isStartupGate) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SystemPermissionsProvider>(
      builder: (context, p, _) {
        return PopScope(
          // Startup gate: no back-door into the app. Back = confirm exit.
          canPop: !widget.isStartupGate,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && widget.isStartupGate) _confirmExit();
          },
          child: Scaffold(
            backgroundColor: SDESColors.bg,
            body: CosmicBackground(
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SDESStatusBar(),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              GestureDetector(
                                onTap: () => Navigator.pop(context),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: SDESColors.surface,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                        color: SDESColors.borderSlate),
                                  ),
                                  child: const Icon(
                                      Icons.arrow_back_ios_new_rounded,
                                      size: 16,
                                      color: SDESColors.textSecondary),
                                ),
                              ),
                              const SizedBox(width: 12),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Permission Steps',
                                        style: TextStyle(
                                            fontFamily: 'SpaceGrotesk',
                                            fontSize: 20,
                                            fontWeight: FontWeight.w700,
                                            color:
                                                SDESColors.textPrimary)),
                                    Text(
                                        '1 tap each — jumps to system settings',
                                        style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12,
                                            color: SDESColors.textMuted)),
                                  ],
                                ),
                              ),
                              SDESBadge(
                                text:
                                    '${p.grantedCount}/${p.totalCount}',
                                color: p.coreReady
                                    ? SDESColors.emerald
                                    : SDESColors.amber,
                                fontSize: 10,
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: LinearProgressIndicator(
                              value: p.progress,
                              minHeight: 6,
                              backgroundColor: SDESColors.surface,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                p.coreReady
                                    ? SDESColors.emerald
                                    : SDESColors.violet,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 4),
                        children: [
                          Consumer<ReminderProvider>(
                            builder: (context, reminders, _) => _permTile(
                              icon: Icons.mark_chat_read_rounded,
                              color: SDESColors.emerald,
                              title: 'Post Notifications',
                              subtitle:
                                  '1 tap to App info — without this all SDES alerts are silently blocked.',
                              granted: reminders.notificationsGranted,
                              loading: false,
                              // App-info page always works, even after the
                              // system dialog was permanently denied.
                              // Re-check status when the user comes back.
                              onEnable: () async {
                                await SystemPermissions.openAppSettings();
                                await Future.delayed(
                                    const Duration(milliseconds: 800));
                                if (!context.mounted) return;
                                await Provider.of<ReminderProvider>(context,
                                        listen: false)
                                    .requestPostNotifications();
                              },
                            ),
                          ),
                          _permTile(
                            icon: Icons.notifications_active_rounded,
                            color: SDESColors.cyan,
                            title: 'Notification Access',
                            subtitle:
                                'Read notifications to suppress distractions during focus (like Regain).',
                            granted: p.notification,
                            loading: p.loading,
                            onEnable: () =>
                                _openAndRefresh(p.openNotification),
                          ),
                          _permTile(
                            icon: Icons.layers_rounded,
                            color: SDESColors.violet,
                            title: 'Display Over Other Apps',
                            subtitle:
                                'Show block overlay + floating focus bubble on top of distracting apps.',
                            granted: p.overlay,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openOverlay),
                          ),
                          _permTile(
                            icon: Icons.accessibility_new_rounded,
                            color: SDESColors.emerald,
                            title: 'Accessibility (App Blocking)',
                            subtitle:
                                'Detect blocked apps opening and show SHIELD ON screen instantly.',
                            granted: p.accessibility,
                            loading: p.loading,
                            onEnable: () =>
                                _openAndRefresh(p.openAccessibility),
                          ),
                          _permTile(
                            icon: Icons.battery_charging_full_rounded,
                            color: SDESColors.textSecondary,
                            title: 'Battery Unrestricted',
                            subtitle:
                                'Keep enforcement + alarms alive in background.',
                            granted: p.battery,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openBattery),
                          ),
                          _permTile(
                            icon: Icons.alarm_rounded,
                            color: SDESColors.rose,
                            title: 'Exact Alarms',
                            subtitle:
                                'Fire schedule + focus timers at the exact minute (Android 12+).',
                            granted: p.exactAlarm,
                            loading: p.loading,
                            onEnable: () =>
                                _openAndRefresh(p.openExactAlarm),
                          ),
                          _permTile(
                            icon: Icons.query_stats_rounded,
                            color: SDESColors.cyan,
                            title: 'Usage Access',
                            subtitle:
                                'Measure app usage for reports + focus score.',
                            granted: p.usage,
                            loading: p.loading,
                            onEnable: () => _openAndRefresh(p.openUsage),
                          ),
                          const SizedBox(height: 12),
                          SDESButton(
                            label: p.coreReady
                                ? 'ALL CORE READY — CONTINUE'
                                : 'REFRESH STATUS',
                            icon: p.coreReady
                                ? Icons.check_circle_rounded
                                : Icons.refresh_rounded,
                            onTap: () async {
                              await p.refresh();
                              if (!context.mounted) return;
                              if (p.coreReady) {
                                _continueIntoApp(p);
                              } else {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Enable Notification + Overlay + Accessibility to continue — 1 tap each above.'),
                                    duration: Duration(seconds: 3),
                                  ),
                                );
                              }
                            },
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Tip: tap ENABLE, toggle ON in system settings, press Back — status auto-refreshes.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 11,
                                color: SDESColors.textMuted),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ],
                ),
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
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SDESColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: granted
              ? SDESColors.emerald.withOpacity(0.35)
              : SDESColors.borderSlate,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: color.withOpacity(0.3)),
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
                      child: Text(title,
                          style: const TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: SDESColors.textPrimary)),
                    ),
                    SDESBadge(
                      text: granted ? 'GRANTED' : 'REQUIRED',
                      color: granted
                          ? SDESColors.emerald
                          : SDESColors.amber,
                      fontSize: 8,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(subtitle,
                    style: const TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 11,
                        color: SDESColors.textMuted)),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: granted
                      ? const Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                size: 14, color: SDESColors.emerald),
                            SizedBox(width: 6),
                            Text('Enabled — you are protected',
                                style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11,
                                    color: SDESColors.emerald)),
                          ],
                        )
                      : SDESButton(
                          label: loading ? 'CHECKING...' : 'ENABLE (1-TAP)',
                          icon: Icons.open_in_new_rounded,
                          isSmall: true,
                          onTap: loading ? null : onEnable,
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
