import 'dart:async';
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
import '../providers/tutorial_provider.dart';
import '../widgets/spotlight_tutorial_overlay.dart';
import 'today_screen.dart';
import 'schedule_screen.dart';
import 'app_restrictions_screen.dart';
import 'more_screen.dart';

/// Clean 4-tab SDES Mobile shell (Home with Focus Timer, Schedule, Shield, More)
/// with zero overlapping floating Speed Dial clutter.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> with WidgetsBindingObserver {
  int _currentIndex = 0;

  final List<Widget> _screens = const [
    TodayScreen(),
    ScheduleScreen(),
    AppRestrictionsScreen(),
    MoreScreen(),
  ];

  Timer? _autoStartTicker;
  Timer? _initialAutoStartTimer;
  final Set<String> _autoStartedIds = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _wireDesktopSync();
      _handleNativeAutoStart();
      context.read<SystemPermissionsProvider>().refresh();

      final tutorial = context.read<TutorialProvider>();
      tutorial.attachTabSwitcher((idx) {
        if (mounted) setState(() => _currentIndex = idx);
      });
      tutorial.maybeStartWelcomeOnFirstLaunch();

      _autoStartTicker?.cancel();
      _autoStartTicker = Timer.periodic(const Duration(seconds: 30), (_) {
        _checkTimeHitAutoStart();
      });
      _initialAutoStartTimer?.cancel();
      _initialAutoStartTimer = Timer(const Duration(seconds: 4), () {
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
      mobileAppsProvider: () => settings.blockedApps
          .map((a) => {'name': a.name, 'packageName': a.packageName})
          .toList(),
      onSnapshot: (snap) {
        if (!mounted) return;
        if (settings.isMobileOnly) return;
        final blockPkgs = settings.activeBlockedPackages;
        schedule.defaultAllowed = settings.allowedDuringFocusPackages;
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
          allowedApps: snap.mobileAllowedApps.isNotEmpty
              ? snap.mobileAllowedApps
              : settings.allowedDuringFocusPackages,
        );
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
      final settings = context.read<SettingsProvider>();
      final appState = context.read<AppStateProvider>();
      if (!settings.isMobileOnly && appState.isPaired) {
        appState.syncNow(silent: true);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoStartTicker?.cancel();
    _initialAutoStartTimer?.cancel();
    try {
      context.read<TutorialProvider>().attachTabSwitcher(null);
    } catch (_) {}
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
      var allowed = <String>[];
      var mode = 'both';
      schedule.defaultAllowed = context.read<SettingsProvider>().allowedDuringFocusPackages;
      var duration = const Duration(minutes: 25);
      var slot = '';
      for (final b in schedule.blocks) {
        if (b.id == blockId) {
          title = b.title;
          apps = b.blockedApps;
          allowed = schedule.allowedFor(b);
          mode = b.deviceMode;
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
        deviceMode: mode,
        allowed: allowed,
      );
    } catch (_) {}
  }

  Future<void> _checkTimeHitAutoStart() async {
    if (!mounted) return;
    try {
      final schedule = context.read<ScheduleProvider>();
      final focus = context.read<FocusProvider>();
      if (focus.state == FocusState.running) return;
      schedule.defaultAllowed = context.read<SettingsProvider>().allowedDuringFocusPackages;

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
              allowed: schedule.allowedFor(b),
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
    List<String> allowed = const [],
  }) {
    if (!mounted) return;
    final focus = context.read<FocusProvider>();
    if (focus.state == FocusState.running) return;
    final settings = context.read<SettingsProvider>();
    final reminders = context.read<ReminderProvider>();

    focus.setTask(title, slot, duration, deviceMode: deviceMode);
    focus.setBlockedApps(apps);
    focus.startFocusWith(
      extraApps: settings.activeBlockedPackages,
      blockAll: true,
      allowedApps: allowed,
    );
    reminders.announceAutoStart(title, focus.blockedApps.length);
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
              setState(() => _currentIndex = i);
              context.read<TutorialProvider>().onTabChanged(i);
            },
          ),
        ),
        const SpotlightTutorialOverlay(),
      ],
    );
  }
}
