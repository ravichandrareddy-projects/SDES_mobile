import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BlockedApp {
  final String name;
  final String packageName;
  final Uint8List? icon;
  bool isBlocked;
  bool blockDuringFocus;
  bool blockAlways;

  BlockedApp({
    required this.name,
    required this.packageName,
    this.icon,
    this.isBlocked = true,
    this.blockDuringFocus = true,
    this.blockAlways = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'packageName': packageName,
        'isBlocked': isBlocked,
        'blockDuringFocus': blockDuringFocus,
        'blockAlways': blockAlways,
      };

  factory BlockedApp.fromJson(Map<String, dynamic> j) => BlockedApp(
        name: j['name'] ?? '',
        packageName: j['packageName'] ?? '',
        isBlocked: j['isBlocked'] ?? true,
        blockDuringFocus: j['blockDuringFocus'] ?? true,
        blockAlways: j['blockAlways'] ?? false,
      );
}

class SettingsProvider extends ChangeNotifier {
  List<BlockedApp> _blockedApps = [];

  bool _darkMode = true;
  bool _ambientAnimations = true;
  bool _hapticFeedback = true;
  double _textScale = 1.0;
  String _notificationStyle = 'minimal';
  bool _lockscreenCountdown = true;
  bool _maskSensitive = false;

  static const statusBarColors = {
    'Lavender': 0xffd6cff9,
    'Sky': 0xffc7e4ff,
    'Mint': 0xffbdebdc,
    'Peach': 0xffffd7c6,
    'Plum': 0xff563680,
    'Midnight': 0xff191638,
  };
  String _barName = 'Lavender';
  String get barName => _barName;
  int get barColor => statusBarColors[_barName]!;
  Future<void> setStatusBar(String name) async {
    if (!statusBarColors.containsKey(name)) return;
    _barName = name;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('status_bar_color', name);
  }

  int _focusDurationMinutes = 50;
  int _breakDurationMinutes = 10;
  int _longBreakMinutes = 30;
  int _sessionsBeforeLongBreak = 4;
  bool _speakResults = false;
  String _enforceLevel = 'strict';

  String _alarmTone = 'Cyber Pulse';
  bool _vibration = true;
  String _vibratePattern = 'escalating';
  int _snoozeLimit = 1;
  int _snoozeDuration = 5;
  bool _crescendoAlarm = true;
  bool _screenFlash = true;

  bool _usageAccess = false;
  bool _overlayPermission = false;
  bool _notificationAccess = false;
  bool _batteryOptimization = false;
  bool _alarmPermission = true;

  String _serverIp = '';
  int _serverPort = 4721;
  bool _autoSync = true;
  static const MethodChannel _blockerChannel = MethodChannel('com.sdes.focus/blocker');

  bool _socialOnly = false;
  bool get socialOnly => _socialOnly;
  List<String> _socialApps = [];
  List<String> get socialApps => List.unmodifiable(_socialApps);
  String? _socialSelection;
  String? get socialSelection => _socialSelection;

  Future<void> selectSocialApps(List<String> apps, {String? iosSelection}) async {
    _socialApps = apps.toSet().toList();
    _socialSelection = iosSelection;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('social_apps', _socialApps);
    if (iosSelection != null) await prefs.setString('social_ios', iosSelection);
    notifyListeners();
  }

  Future<void> choosePurpose(
      {required bool socialOnly, required bool laptop, required bool extension}) async {
    _socialOnly = socialOnly;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sdes_social_only', socialOnly);
    await setDeviceScope(useDesktop: laptop && !socialOnly, useExtension: extension);
  }

  bool _useDesktopCompanion = false;
  bool _useBrowserExtension = false;
  bool _blockAllDuringFocus = false;
  bool _scanningApps = false;
  bool _appsScanned = false;
  // Strict whitelist for Block-All mode. Starts EMPTY => every non-system app is blocked.
  final Set<String> _strictWhitelist = <String>{};

  bool isStrictAllowed(String pkg) => _strictWhitelist.contains(pkg);

  bool get useDesktopCompanion => _useDesktopCompanion;
  bool get useBrowserExtension => _useBrowserExtension;
  bool get isMobileOnly => !_useDesktopCompanion;
  bool get blockAllDuringFocus => _blockAllDuringFocus;

  List<BlockedApp> get blockedApps => _blockedApps;
  List<BlockedApp> get installedApps => _blockedApps;
  bool get scanningApps => _scanningApps;
  bool get appsScanned => _appsScanned;
  bool get darkMode => _darkMode;
  bool get ambientAnimations => _ambientAnimations;
  bool get hapticFeedback => _hapticFeedback;
  double get textScale => _textScale;
  String get notificationStyle => _notificationStyle;
  bool get lockscreenCountdown => _lockscreenCountdown;
  bool get maskSensitive => _maskSensitive;
  int get focusDurationMinutes => _focusDurationMinutes;
  int get breakDurationMinutes => _breakDurationMinutes;
  String get alarmTone => _alarmTone;
  bool get vibration => _vibration;
  String get vibratePattern => _vibratePattern;
  int get snoozeLimit => _snoozeLimit;
  int get snoozeDuration => _snoozeDuration;
  bool get crescendoAlarm => _crescendoAlarm;
  bool get screenFlash => _screenFlash;
  bool get usageAccess => _usageAccess;
  bool get overlayPermission => _overlayPermission;
  bool get notificationAccess => _notificationAccess;
  bool get batteryOptimization => _batteryOptimization;
  bool get alarmPermission => _alarmPermission;
  String get serverIp => _serverIp;
  int get serverPort => _serverPort;
  bool get autoSync => _autoSync;
  String get enforceLevel => _enforceLevel;
  int get longBreakMinutes => _longBreakMinutes;
  int get sessionsBeforeLongBreak => _sessionsBeforeLongBreak;
  bool get speakResults => _speakResults;

  List<String> get activeBlockedPackages =>
      _blockedApps.where((a) => blocksInFocus(a)).map((a) => a.packageName).toList();

  List<String> get alwaysBlockedPackages =>
      _blockedApps.where((a) => a.blockAlways).map((a) => a.packageName).toList();

  List<String> get allowedDuringFocusPackages => _blockAllDuringFocus
      ? _strictWhitelist.toList()
      : _blockedApps
          .where((a) => !a.isBlocked && !a.blockDuringFocus && !a.blockAlways)
          .map((a) => a.packageName)
          .toList();

  Future<void> setBlockAllDuringFocus(bool value) async {
    _blockAllDuringFocus = value;
    await _persist();
    notifyListeners();
  }

  Future<void> setDeviceScope({
    required bool useDesktop,
    required bool useExtension,
  }) async {
    _useDesktopCompanion = useDesktop && !_socialOnly;
    _useBrowserExtension = _useDesktopCompanion ? useExtension : false;
    await _persist();
    notifyListeners();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final rawApps = prefs.getStringList('sdes_blocked_apps_v2');
    if (rawApps != null && rawApps.isNotEmpty) {
      try {
        _blockedApps =
            rawApps.map((s) => BlockedApp.fromJson(jsonDecode(s) as Map<String, dynamic>)).toList();
      } catch (_) {}
    }
    final bar = prefs.getString('status_bar_color');
    if (bar != null && statusBarColors.containsKey(bar)) _barName = bar;
    _focusDurationMinutes = prefs.getInt('sdes_focus_mins') ?? _focusDurationMinutes;
    _breakDurationMinutes = prefs.getInt('sdes_break_mins') ?? _breakDurationMinutes;
    _speakResults = prefs.getBool('sdes_speak_results') ?? _speakResults;
    _enforceLevel = prefs.getString('sdes_enforce_level') ?? _enforceLevel;
    _maskSensitive = prefs.getBool('sdes_mask_sensitive') ?? _maskSensitive;
    _notificationStyle = prefs.getString('sdes_notif_style') ?? _notificationStyle;
    _lockscreenCountdown = prefs.getBool('sdes_lockscreen_cd') ?? _lockscreenCountdown;
    _ambientAnimations = prefs.getBool('sdes_ambient_anim') ?? _ambientAnimations;
    _hapticFeedback = prefs.getBool('sdes_haptic') ?? _hapticFeedback;
    _socialOnly = prefs.getBool('sdes_social_only') ?? false;
    _socialApps = prefs.getStringList('social_apps') ?? [];
    _socialSelection = prefs.getString('social_ios');
    _useDesktopCompanion = !_socialOnly && (prefs.getBool('sdes_use_desktop_v1') ?? false);
    _useBrowserExtension = prefs.getBool('sdes_use_extension_v1') ?? false;
    _blockAllDuringFocus = prefs.getBool('sdes_block_all_focus_v1') ?? false;
    _strictWhitelist
      ..clear()
      ..addAll(prefs.getStringList('sdes_strict_whitelist_v1') ?? const <String>[]);
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'sdes_blocked_apps_v2',
      _blockedApps.map((a) => jsonEncode(a.toJson())).toList(),
    );
    await prefs.setInt('sdes_focus_mins', _focusDurationMinutes);
    await prefs.setInt('sdes_break_mins', _breakDurationMinutes);
    await prefs.setBool('sdes_speak_results', _speakResults);
    await prefs.setString('sdes_enforce_level', _enforceLevel);
    await prefs.setBool('sdes_mask_sensitive', _maskSensitive);
    await prefs.setString('sdes_notif_style', _notificationStyle);
    await prefs.setBool('sdes_lockscreen_cd', _lockscreenCountdown);
    await prefs.setBool('sdes_ambient_anim', _ambientAnimations);
    await prefs.setBool('sdes_haptic', _hapticFeedback);
    await prefs.setBool('sdes_use_desktop_v1', _useDesktopCompanion);
    await prefs.setBool('sdes_use_extension_v1', _useBrowserExtension);
    await prefs.setBool('sdes_block_all_focus_v1', _blockAllDuringFocus);
    await prefs.setStringList('sdes_strict_whitelist_v1', _strictWhitelist.toList());
  }

  String? scanError;

  Future<void> scanInstalledAppsInBackground({bool force = false}) async {
    if (defaultTargetPlatform == TargetPlatform.iOS || _scanningApps || (_appsScanned && !force)) return;
    _scanningApps = true;
    scanError = null;
    notifyListeners();
    try {
      final rows = await _blockerChannel.invokeListMethod<dynamic>('listApps') ?? [];
      final previous = {for (final app in _blockedApps) app.packageName: app};
      final apps = <BlockedApp>[];
      for (final row in rows) {
        final pkg = row['package'] as String;
        final old = previous[pkg];
        apps.add(BlockedApp(
          name: row['name'] as String,
          packageName: pkg,
          icon: row['icon'] as Uint8List?,
          blockDuringFocus: old?.blockDuringFocus ?? false,
          blockAlways: old?.blockAlways ?? false,
          isBlocked: old?.blockDuringFocus ?? false,
        ));
      }
      apps.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      if (apps.isNotEmpty) {
        _blockedApps = apps;
        _appsScanned = true;
        await _persist();
      } else {
        scanError = 'No apps found. Refresh to try again.';
      }
    } on MissingPluginException {
      scanError = 'App list unavailable on this platform.';
    } on PlatformException {
      scanError = 'Could not load apps. Refresh to try again.';
    } finally {
      _scanningApps = false;
      notifyListeners();
    }
  }

  bool blocksInFocus(BlockedApp app) =>
      _blockAllDuringFocus ? !isStrictAllowed(app.packageName) : app.blockDuringFocus;

  void setFocusSelection(Iterable<String> packages, bool selected) {
    final targets = packages.toSet();
    for (final app in _blockedApps.where((a) => targets.contains(a.packageName))) {
      if (_blockAllDuringFocus) {
        if (selected) {
          _strictWhitelist.remove(app.packageName);
        } else {
          _strictWhitelist.add(app.packageName);
        }
      } else {
        app.blockDuringFocus = app.isBlocked = selected;
      }
    }
    unawaited(_persist());
    notifyListeners();
  }

  void toggleAlwaysBlock(String packageName) {
    final app = _blockedApps.firstWhere((a) => a.packageName == packageName);
    app.blockAlways = !app.blockAlways;
    unawaited(_persist());
    notifyListeners();
  }

  void setNotificationStyle(String style) {
    _notificationStyle = style;
    unawaited(_persist());
    notifyListeners();
  }

  void toggleLockscreenCountdown() {
    _lockscreenCountdown = !_lockscreenCountdown;
    unawaited(_persist());
    notifyListeners();
  }

  void toggleMaskSensitive() {
    _maskSensitive = !_maskSensitive;
    unawaited(_persist());
    notifyListeners();
  }

  void setFocusDuration(int min) {
    _focusDurationMinutes = min;
    unawaited(_persist());
    notifyListeners();
  }

  void setBreakDuration(int min) {
    _breakDurationMinutes = min;
    unawaited(_persist());
    notifyListeners();
  }

  void setAlarmTone(String tone) {
    _alarmTone = tone;
    notifyListeners();
  }

  void toggleVibration() {
    _vibration = !_vibration;
    notifyListeners();
  }

  void setVibratePattern(String p) {
    _vibratePattern = p;
    notifyListeners();
  }

  void setSnoozeLimit(int n) {
    _snoozeLimit = n;
    notifyListeners();
  }

  void toggleCrescendo() {
    _crescendoAlarm = !_crescendoAlarm;
    notifyListeners();
  }

  void toggleScreenFlash() {
    _screenFlash = !_screenFlash;
    notifyListeners();
  }

  void toggleUsageAccess() {
    _usageAccess = !_usageAccess;
    notifyListeners();
  }

  void toggleOverlayPermission() {
    _overlayPermission = !_overlayPermission;
    notifyListeners();
  }

  void toggleNotificationAccess() {
    _notificationAccess = !_notificationAccess;
    notifyListeners();
  }

  void toggleBatteryOptimization() {
    _batteryOptimization = !_batteryOptimization;
    notifyListeners();
  }

  void setServerIp(String ip) {
    _serverIp = ip;
    notifyListeners();
  }

  void setEnforceLevel(String level) {
    _enforceLevel = level;
    unawaited(_persist());
    notifyListeners();
  }

  void setSpeakResults(bool enabled) {
    _speakResults = enabled;
    unawaited(_persist());
    notifyListeners();
  }

  void setHapticFeedback(bool v) {
    _hapticFeedback = v;
    unawaited(_persist());
    notifyListeners();
  }

  void setAmbientAnimations(bool v) {
    _ambientAnimations = v;
    unawaited(_persist());
    notifyListeners();
  }
}
