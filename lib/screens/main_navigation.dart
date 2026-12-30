import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/schedule_provider.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/tutorial_provider.dart';
import '../widgets/spotlight_tutorial_overlay.dart';
import 'today_screen.dart';
import 'social_home.dart';
import 'connection_center_screen.dart';
import 'schedule_screen.dart';
import 'app_restrictions_screen.dart';
import 'more_screen.dart';

/// Clean 4-tab SDOES Mobile shell (Home with Focus Timer, Schedule, Shield, More)
/// with zero overlapping floating Speed Dial clutter.
class MainNavigation extends StatefulWidget {
  final bool openPairing;
  const MainNavigation({super.key, this.openPairing = false});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> with WidgetsBindingObserver {
  final _tabs = <int>[0];
  int get _currentIndex => _tabs.last;

  void _visit(int index) {
    if (!mounted || index == _currentIndex) return;
    setState(() {
      if (index == 0) {
        _tabs.removeRange(1, _tabs.length);
      } else {
        _tabs.add(index);
      }
    });
  }

  void _back(bool didPop, Object? result) {
    if (didPop) return;
    final tutorial = context.read<TutorialProvider>();
    if (!_social && tutorial.isTourActive) {
      tutorial.skipTour();
    } else if (!_social && tutorial.contextualPrompt != null) {
      tutorial.dismissContextualPrompt();
    } else if (_tabs.length > 1) {
      setState(() {
        _tabs.removeLast();
      });
      if (!_social) tutorial.onTabChanged(_currentIndex);
    }
  }

  late bool _social;
  List<Widget> get _screens => _social
      ? const [SocialHome(), MoreScreen()]
      : const [
          TodayScreen(),
          ScheduleScreen(),
          AppRestrictionsScreen(),
          MoreScreen(),
        ];

  @override
  void initState() {
    super.initState();
    _social = context.read<SettingsProvider>().socialOnly;
    WidgetsBinding.instance.addObserver(this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _wireDesktopSync();
      context.read<SystemPermissionsProvider>().refresh();

      final tutorial = context.read<TutorialProvider>();
      if (!_social) tutorial.attachTabSwitcher(_visit);
      if (widget.openPairing && !_social) {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const ConnectionCenterScreen()));
      } else if (!_social) {
        tutorial.maybeStartWelcomeOnFirstLaunch();
      }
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
      mobileAppsProvider: () =>
          settings.blockedApps.map((a) => {'name': a.name, 'packageName': a.packageName}).toList(),
      onSnapshot: (snap) {
        if (!mounted) return;
        if (settings.isMobileOnly) return;
        schedule.syncDesktop(snap);
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
      context.read<ScheduleProvider>().refresh();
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
    try {
      context.read<TutorialProvider>().attachTabSwitcher(null);
    } catch (_) {}
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final social = context.select<SettingsProvider, bool>((s) => s.socialOnly);
    if (social != _social) {
      _social = social;
      _tabs
        ..clear()
        ..add(0);
      final tutorial = context.read<TutorialProvider>();
      tutorial.attachTabSwitcher(_social ? null : _visit);
    }
    final tint = Color(context.select<SettingsProvider, int>((s) => s.barColor));
    final dark = ThemeData.estimateBrightnessForColor(tint) == Brightness.dark;
    final tutorialOpen = !_social &&
        context.select<TutorialProvider, bool>((t) => t.isTourActive || t.contextualPrompt != null);
    return PopScope<Object?>(
      canPop: _currentIndex == 0 && !tutorialOpen,
      onPopInvokedWithResult: _back,
      child: Stack(
        children: [
          Scaffold(
            backgroundColor: SDESColors.bg,
            body: IndexedStack(
              index: _currentIndex,
              children: [
                for (var i = 0; i < _screens.length; i++)
                  TickerMode(enabled: _currentIndex == i, child: _screens[i])
              ],
            ),
            bottomNavigationBar: _social
                ? NavigationBar(
                    backgroundColor: Colors.white,
                    indicatorColor: const Color(0xffd2f3e6),
                    selectedIndex: _currentIndex,
                    onDestinationSelected: _visit,
                    destinations: const [
                      NavigationDestination(
                          icon: Icon(Icons.home_outlined),
                          selectedIcon: Icon(Icons.home_rounded, color: Color(0xff143a42)),
                          label: 'Home'),
                      NavigationDestination(icon: Icon(Icons.more_horiz_rounded), label: 'More'),
                    ],
                  )
                : SDESBottomNav(
                    currentIndex: _currentIndex,
                    onTap: (i) {
                      _visit(i);
                      context.read<TutorialProvider>().onTabChanged(i);
                    },
                  ),
          ),
          Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: MediaQuery.viewPaddingOf(context).top,
              child: IgnorePointer(
                  child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
                  statusBarBrightness: dark ? Brightness.dark : Brightness.light,
                ),
                child: ColoredBox(color: tint),
              ))),
          if (!_social) const SpotlightTutorialOverlay(),
        ],
      ),
    );
  }
}
