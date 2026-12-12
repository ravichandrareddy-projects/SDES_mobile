import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/schedule_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/reminder_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'today_screen.dart';
import 'schedule_screen.dart';
import 'focus_screen.dart';
import 'app_restrictions_screen.dart';
import 'more_screen.dart';
import 'reminders_screen.dart';
import 'alarm_config_screen.dart';
import 'schedule_detail_screen.dart';
import 'ai_schedule_bridge_sheet.dart';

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

  final List<Widget> _screens = const [
    TodayScreen(),
    ScheduleScreen(),
    FocusScreen(),
    AppRestrictionsScreen(),
    MoreScreen(),
  ];

  Timer? _autoStartTicker;
  final Set<String> _autoStartedIds = {};

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );
    _fabScale = CurvedAnimation(parent: _fabController, curve: Curves.easeOutBack);
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _wireDesktopSync();
      _handleNativeAutoStart();
      context.read<SystemPermissionsProvider>().refresh();

      _autoStartTicker?.cancel();
      _autoStartTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        _checkTimeHitAutoStart();
      });
      Future.delayed(const Duration(seconds: 4), () {
        if (mounted) _checkTimeHitAutoStart();
      });
    });
  }

  void _wireDesktopSync() {
    if (!mounted) return;
    final appState = context.read<AppStateProvider>();
    final schedule = context.read<ScheduleProvider>();
    final focus = context.read<FocusProvider>();
    final settings = context.read<SettingsProvider>();

    appState.attachSyncCallbacks(
      isBlocking: () => focus.state == FocusState.running,
      onSnapshot: (snap) {
        if (!mounted) return;
        final blockPkgs = settings.activeBlockedPackages;
        schedule.mergeDesktopSchedule(
          snap.todaySchedule,
          defaultBlockedPackages: blockPkgs,
        );
        focus.syncFromDesktopSession(
          isActive: snap.isActive,
          scheduleId: snap.scheduleId,
          taskName: snap.taskName,
          endTimeMs: snap.endTimeMs,
          deviceMode: snap.deviceMode,
          blockPackages: blockPkgs,
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
      final appState = context.read<AppStateProvider>();
      if (appState.isPaired) {
        appState.syncNow(silent: true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoStartTicker?.cancel();
    _fabController.dispose();
    super.dispose();
  }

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

  Future<void> _checkTimeHitAutoStart() async {
    if (!mounted) return;
    try {
      final schedule = context.read<ScheduleProvider>();
      final focus = context.read<FocusProvider>();
      if (focus.state == FocusState.running) return;

      final now = DateTime.now();
      final fmt = DateFormat('h:mm a');
      for (final b in schedule.blocks) {
        if (b.isCompleted || b.blockType == 'break' || _autoStartedIds.contains(b.id)) continue;
        try {
          final s = fmt.parse(b.startTime);
          final e = fmt.parse(b.endTime);
          final start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
          final end = DateTime(now.year, now.month, now.day, e.hour, e.minute);
          if (!now.isBefore(start) && now.isBefore(end)) {
            _autoStartedIds.add(b.id);
            var duration = end.difference(now);
            if (duration.inMinutes < 1) duration = const Duration(minutes: 1);
            _beginAutoSession(
              id: b.id,
              title: b.title,
              slot: '${b.startTime} — ${b.endTime}',
              duration: duration,
              apps: b.blockedApps,
              deviceMode: b.deviceMode,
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
    String deviceMode = 'both',
  }) {
    if (!mounted) return;
    final focus = context.read<FocusProvider>();
    if (focus.state == FocusState.running) return;
    final settings = context.read<SettingsProvider>();
    final reminders = context.read<ReminderProvider>();

    focus.setTask(title, slot, duration, deviceMode: deviceMode);
    focus.setBlockedApps(apps);
    focus.startFocusWith(extraApps: settings.activeBlockedPackages);
    reminders.announceAutoStart(title, focus.blockedApps.length);
  }

  void _toggleFab() {
    setState(() => _fabOpen = !_fabOpen);
    if (_fabOpen) {
      _fabController.forward();
    } else {
      _fabController.reverse();
    }
  }

  void _closeFab() {
    if (!_fabOpen) return;
    setState(() => _fabOpen = false);
    _fabController.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Stack(
      children: [
        Scaffold(
          backgroundColor: SDESColors.bg,
          extendBody: true,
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
        if (_fabOpen)
          GestureDetector(
            onTap: _closeFab,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
              child: Container(color: Colors.black.withOpacity(0.42)),
            ),
          ),
        // Floating curved glass Speed Dial FAB
        Positioned(
          right: 20,
          bottom: 92 + bottomPad,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_fabOpen) ...[
                _SpeedDialItem(
                  label: 'Generate with AI',
                  icon: Icons.auto_awesome_rounded,
                  color: SDESColors.cyanLight,
                  scale: _fabScale,
                  onTap: () {
                    _closeFab();
                    AiScheduleBridgeSheet.open(context);
                  },
                ),
                const SizedBox(height: 10),
                _SpeedDialItem(
                  label: 'New Block',
                  icon: Icons.calendar_today_rounded,
                  color: SDESColors.violetLight,
                  scale: _fabScale,
                  onTap: () {
                    _closeFab();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _SpeedDialItem(
                  label: 'Reminders',
                  icon: Icons.notifications_active_rounded,
                  color: SDESColors.emerald,
                  scale: _fabScale,
                  onTap: () {
                    _closeFab();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const RemindersScreen()),
                    );
                  },
                ),
                const SizedBox(height: 10),
                _SpeedDialItem(
                  label: 'Alarms',
                  icon: Icons.alarm_rounded,
                  color: SDESColors.amber,
                  scale: _fabScale,
                  onTap: () {
                    _closeFab();
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const AlarmConfigScreen()),
                    );
                  },
                ),
                const SizedBox(height: 14),
              ],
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
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.32), width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: (_fabOpen ? SDESColors.rose : SDESColors.cyan).withOpacity(0.42),
                        blurRadius: 20,
                        offset: const Offset(0, 6),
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
  final VoidCallback onTap;

  const _SpeedDialItem({
    required this.label,
    required this.icon,
    required this.color,
    required this.scale,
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
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xCC0F172A),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.16)),
                    ),
                    child: Text(label, style: SDESFonts.body(size: 13, weight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [color.withOpacity(0.32), color.withOpacity(0.14)],
                  ),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: color.withOpacity(0.55)),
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
