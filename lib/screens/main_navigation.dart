import 'dart:async';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import 'today_screen.dart';
import 'schedule_screen.dart';
import 'focus_screen.dart';
import 'app_restrictions_screen.dart';
import 'more_screen.dart';
import 'reminders_screen.dart';
import 'alarm_config_screen.dart';
import 'schedule_detail_screen.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'permissions_setup_screen.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int _currentIndex = 0;
  bool _fabOpen = false;
  late AnimationController _fabController;
  late Animation<double> _fabScale;

  final List<Widget> _screens = [
    const TodayScreen(),
    const ScheduleScreen(),
    const FocusScreen(),
    const AppRestrictionsScreen(),
    const MoreScreen(),
  ];

  Timer? _autoStartTicker;
  final Set<String> _autoStartedIds = {};
  bool _permDialogShowing = false;

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(vsync: this, duration: const Duration(milliseconds: 220));
    _fabScale = CurvedAnimation(parent: _fabController, curve: Curves.easeOutBack);
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _handleNativeAutoStart();
      _permissionWatchdog();
      _autoStartTicker?.cancel();
      _autoStartTicker =
          Timer.periodic(const Duration(seconds: 30), (_) {
        _checkTimeHitAutoStart();
        _permissionWatchdog();
      });
      // Run once shortly after launch too.
      Future.delayed(const Duration(seconds: 5), () {
        if (mounted) _checkTimeHitAutoStart();
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _permissionWatchdog();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoStartTicker?.cancel();
    _fabController.dispose();
    super.dispose();
  }

  /// Enforcement watchdog: if a core permission (notification listener,
  /// overlay, accessibility) gets revoked mid-use, block the UI with a
  /// non-dismissible prompt until it is re-granted. This is what keeps
  /// users from running unprotected and then blaming the app.
  Future<void> _permissionWatchdog() async {
    if (!mounted || _permDialogShowing) return;
    try {
      final perms = context.read<SystemPermissionsProvider>();
      await perms.refresh();
      if (!mounted || perms.coreReady) return;
      _permDialogShowing = true;
      final missing = <String>[
        if (!perms.notification) 'Notification Access',
        if (!perms.overlay) 'Display Over Apps',
        if (!perms.accessibility) 'Accessibility Blocking',
      ].join(', ');
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: AlertDialog(
            backgroundColor: SDESColors.surface,
            title: const Text('Permissions required',
                style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    fontWeight: FontWeight.w700,
                    color: SDESColors.textPrimary)),
            content: Text(
              'Protection is OFF — missing: $missing.\n\nRe-enable to continue using SDES.',
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  color: SDESColors.textMuted),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context, rootNavigator: true).pop();
                  Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => const PermissionsSetupScreen()));
                },
                child: const Text('ENABLE NOW',
                    style: TextStyle(color: SDESColors.emerald)),
              ),
            ],
          ),
        ),
      );
      _permDialogShowing = false;
      // Loop: still missing after returning? Ask again.
      if (mounted) _permissionWatchdog();
    } catch (_) {
      _permDialogShowing = false;
    }
  }

  /// Case 1: exact alarm fired while UI was dead. Native already engaged
  /// blocking — sync Flutter state so the session shows as running.
  Future<void> _handleNativeAutoStart() async {
    if (!mounted) return;
    try {
      final schedule = context.read<ScheduleProvider>();
      final payload = await schedule.consumeAutoStart();
      if (payload == null || !mounted) return;
      final blockId = payload['blockId'] as String;
      if (blockId.isEmpty || _autoStartedIds.contains(blockId)) return;
      _autoStartedIds.add(blockId);

      var title = payload['title'] as String;
      var apps = List<String>.from(payload['apps'] as List);
      var duration = const Duration(minutes: 25);
      var slot = '';
      for (final b in schedule.blocks) {
        if (b.id == blockId) {
          title = b.title;
          apps = b.blockedApps;
          slot = '${b.startTime} — ${b.endTime}';
          try {
            final fmt = DateFormat('h:mm a');
            final s = fmt.parse(b.startTime);
            final e = fmt.parse(b.endTime);
            final now = DateTime.now();
            final end = DateTime(now.year, now.month, now.day, e.hour, e.minute);
            var mins = end.difference(now).inMinutes;
            if (mins < 1) mins = 1;
            duration = Duration(minutes: mins);
          } catch (_) {}
          break;
        }
      }
      _beginAutoSession(
        id: blockId,
        title: title,
        slot: slot.isEmpty ? 'Auto-started session' : slot,
        duration: duration,
        apps: apps,
      );
    } catch (_) {}
  }

  /// Case 2: app is open and a session's start time hits — no Start press
  /// needed. Mirrors Regain: time hits => session runs + apps block.
  Future<void> _checkTimeHitAutoStart() async {
    if (!mounted) return;
    try {
      final schedule = context.read<ScheduleProvider>();
      final focus = context.read<FocusProvider>();
      if (focus.state == FocusState.running) return;

      final now = DateTime.now();
      final fmt = DateFormat('h:mm a');
      for (final b in schedule.blocks) {
        if (b.isCompleted) continue;
        if (b.blockType == 'break') continue;
        if (_autoStartedIds.contains(b.id)) continue;
        try {
          final s = fmt.parse(b.startTime);
          final e = fmt.parse(b.endTime);
          final start =
              DateTime(now.year, now.month, now.day, s.hour, s.minute);
          final end =
              DateTime(now.year, now.month, now.day, e.hour, e.minute);
          // Fire once any time inside [start, end).
          if (!now.isBefore(start) && now.isBefore(end)) {
            _autoStartedIds.add(b.id);
            var duration = end.difference(now);
            if (duration.inMinutes < 1) {
              duration = const Duration(minutes: 1);
            }
            _beginAutoSession(
              id: b.id,
              title: b.title,
              slot: '${b.startTime} — ${b.endTime}',
              duration: duration,
              apps: b.blockedApps,
            );
            break;
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  void _beginAutoSession({
    required String id,
    required String title,
    required String slot,
    required Duration duration,
    required List<String> apps,
  }) {
    if (!mounted) return;
    final focus = context.read<FocusProvider>();
    if (focus.state == FocusState.running) return;
    final settings = context.read<SettingsProvider>();
    final reminders = context.read<ReminderProvider>();

    focus.setTask(title, slot, duration);
    focus.setBlockedApps(apps);
    final global = settings.blockedApps
        .where((a) => a.isBlocked || a.blockDuringFocus)
        .map((a) => a.packageName)
        .toList();
    focus.startFocusWith(extraApps: global);
    reminders.announceAutoStart(title, focus.blockedApps.length);
    debugPrint('SDES auto-started session $id ($title)');
  }

  void _toggleFab() {
    setState(() => _fabOpen = !_fabOpen);
    if (_fabOpen) _fabController.forward(); else _fabController.reverse();
  }

  void _closeFab() {
    setState(() => _fabOpen = false);
    _fabController.reverse();
  }

  void _openSchedule(BuildContext context) {
    _closeFab();
    final schedule = context.read<ScheduleProvider>();
    if (schedule.blocks.isEmpty) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()));
    } else {
      setState(() => _currentIndex = 1);
    }
  }

  void _openReminders(BuildContext context) {
    _closeFab();
    Navigator.push(context, MaterialPageRoute(builder: (_) => const RemindersScreen()));
  }

  void _openAlarms(BuildContext context) {
    _closeFab();
    Navigator.push(context, MaterialPageRoute(builder: (_) => const AlarmConfigScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Scaffold(
          backgroundColor: SDESColors.bg,
          body: IndexedStack(
            index: _currentIndex,
            children: _screens,
          ),
          bottomNavigationBar: SDESBottomNav(
            currentIndex: _currentIndex,
            onTap: (i) {
              _closeFab();
              setState(() => _currentIndex = i);
            },
          ),
        ),
        // Backdrop to close FAB when tapping outside
        if (_fabOpen)
          GestureDetector(
            onTap: _closeFab,
            child: Container(color: Colors.black.withOpacity(0.45)),
          ),
        // FAB speed dial
        Positioned(
          right: 20,
          bottom: 80 + MediaQuery.of(context).padding.bottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_fabOpen) ...[
                _SpeedDialItem(
                  label: 'Alarms',
                  icon: Icons.alarm_rounded,
                  color: SDESColors.amber,
                  scale: _fabScale,
                  delay: 0,
                  onTap: () => _openAlarms(context),
                ),
                const SizedBox(height: 12),
                _SpeedDialItem(
                  label: 'Reminders',
                  icon: Icons.notifications_active_rounded,
                  color: SDESColors.cyan,
                  scale: _fabScale,
                  delay: 40,
                  onTap: () => _openReminders(context),
                ),
                const SizedBox(height: 12),
                _SpeedDialItem(
                  label: context.read<ScheduleProvider>().blocks.isEmpty ? 'Create Schedule' : 'Schedule',
                  icon: Icons.calendar_today_rounded,
                  color: SDESColors.violet,
                  scale: _fabScale,
                  delay: 80,
                  onTap: () => _openSchedule(context),
                ),
                const SizedBox(height: 16),
              ],
              // Main FAB
              GestureDetector(
                onTap: _toggleFab,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: _fabOpen
                          ? [SDESColors.rose, SDESColors.violet]
                          : [SDESColors.violet, SDESColors.cyan],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: (_fabOpen ? SDESColors.rose : SDESColors.violet).withOpacity(0.5),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: AnimatedRotation(
                    turns: _fabOpen ? 0.125 : 0,
                    duration: const Duration(milliseconds: 220),
                    child: const Icon(Icons.add_rounded, color: Colors.white, size: 28),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SpeedDialItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final Animation<double> scale;
  final int delay;
  final VoidCallback onTap;

  const _SpeedDialItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.scale,
    required this.delay,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      type: MaterialType.transparency,
      child: ScaleTransition(
        scale: scale,
        child: GestureDetector(
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: SDESColors.surface,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: SDESColors.borderSlate),
                ),
                child: Text(label, style: const TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w500, color: SDESColors.textPrimary)),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: color.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withOpacity(0.4)),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
