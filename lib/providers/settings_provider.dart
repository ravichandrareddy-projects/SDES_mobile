import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class BlockedApp {
  final String name;
  final String packageName;
  final String iconType;
  bool isBlocked;
  bool blockDuringFocus;
  bool blockAlways;

  BlockedApp({
    required this.name,
    required this.packageName,
    this.iconType = '',
    this.isBlocked = true,
    this.blockDuringFocus = true,
    this.blockAlways = false,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'packageName': packageName,
        'iconType': iconType,
        'isBlocked': isBlocked,
        'blockDuringFocus': blockDuringFocus,
        'blockAlways': blockAlways,
      };

  factory BlockedApp.fromJson(Map<String, dynamic> j) => BlockedApp(
        name: j['name'] ?? '',
        packageName: j['packageName'] ?? '',
        iconType: j['iconType'] ?? '',
        isBlocked: j['isBlocked'] ?? true,
        blockDuringFocus: j['blockDuringFocus'] ?? true,
        blockAlways: j['blockAlways'] ?? false,
      );
}

class SettingsProvider extends ChangeNotifier {
  List<BlockedApp> _blockedApps = [
    BlockedApp(name: 'Instagram', packageName: 'com.instagram.android', iconType: 'instagram', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'YouTube', packageName: 'com.google.android.youtube', iconType: 'youtube', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'TikTok', packageName: 'com.zhiliaoapp.musically', iconType: 'tiktok', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'Twitter/X', packageName: 'com.twitter.android', iconType: 'twitter', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'Reddit', packageName: 'com.reddit.frontpage', iconType: 'reddit', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'Netflix', packageName: 'com.netflix.mediaclient', iconType: 'netflix', isBlocked: false, blockDuringFocus: true),
    BlockedApp(name: 'Snapchat', packageName: 'com.snapchat.android', iconType: 'snapchat', isBlocked: true, blockDuringFocus: true),
    BlockedApp(name: 'Discord', packageName: 'com.discord', iconType: 'discord', isBlocked: false, blockDuringFocus: false),
    BlockedApp(name: 'WhatsApp', packageName: 'com.whatsapp', iconType: 'whatsapp', isBlocked: false, blockDuringFocus: false),
    BlockedApp(name: 'Telegram', packageName: 'org.telegram.messenger', iconType: 'telegram', isBlocked: false, blockDuringFocus: false),
  ];

  bool _darkMode = true;
  bool _ambientAnimations = true;
  bool _hapticFeedback = true;
  double _textScale = 1.0;
  String _notificationStyle = 'minimal';
  bool _lockscreenCountdown = true;
  bool _maskSensitive = false;

  int _focusDurationMinutes = 50;
  int _breakDurationMinutes = 10;
  int _longBreakMinutes = 30;
  int _sessionsBeforeLongBreak = 4;
  bool _autoStartBreak = false;
  bool _autoStartFocus = false;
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

  List<BlockedApp> get blockedApps => _blockedApps;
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
  bool get autoStartBreak => _autoStartBreak;
  bool get autoStartFocus => _autoStartFocus;

  List<String> get activeBlockedPackages => _blockedApps
      .where((a) => a.isBlocked || a.blockDuringFocus)
      .map((a) => a.packageName)
      .toList();

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final rawApps = prefs.getStringList('sdes_blocked_apps_v2');
    if (rawApps != null && rawApps.isNotEmpty) {
      try {
        _blockedApps = rawApps
            .map((s) => BlockedApp.fromJson(jsonDecode(s) as Map<String, dynamic>))
            .toList();
      } catch (_) {}
    }
    _focusDurationMinutes = prefs.getInt('sdes_focus_mins') ?? _focusDurationMinutes;
    _breakDurationMinutes = prefs.getInt('sdes_break_mins') ?? _breakDurationMinutes;
    _autoStartBreak = prefs.getBool('sdes_auto_break') ?? _autoStartBreak;
    _autoStartFocus = prefs.getBool('sdes_auto_focus') ?? _autoStartFocus;
    _enforceLevel = prefs.getString('sdes_enforce_level') ?? _enforceLevel;
    _maskSensitive = prefs.getBool('sdes_mask_sensitive') ?? _maskSensitive;
    _notificationStyle = prefs.getString('sdes_notif_style') ?? _notificationStyle;
    _lockscreenCountdown = prefs.getBool('sdes_lockscreen_cd') ?? _lockscreenCountdown;
    _ambientAnimations = prefs.getBool('sdes_ambient_anim') ?? _ambientAnimations;
    _hapticFeedback = prefs.getBool('sdes_haptic') ?? _hapticFeedback;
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
    await prefs.setBool('sdes_auto_break', _autoStartBreak);
    await prefs.setBool('sdes_auto_focus', _autoStartFocus);
    await prefs.setString('sdes_enforce_level', _enforceLevel);
    await prefs.setBool('sdes_mask_sensitive', _maskSensitive);
    await prefs.setString('sdes_notif_style', _notificationStyle);
    await prefs.setBool('sdes_lockscreen_cd', _lockscreenCountdown);
    await prefs.setBool('sdes_ambient_anim', _ambientAnimations);
    await prefs.setBool('sdes_haptic', _hapticFeedback);
  }

  void toggleAppBlock(String name) {
    final idx = _blockedApps.indexWhere((a) => a.name == name);
    if (idx >= 0) {
      _blockedApps[idx].isBlocked = !_blockedApps[idx].isBlocked;
      unawaited(_persist());
      notifyListeners();
    }
  }

  void toggleFocusBlock(String name) {
    final idx = _blockedApps.indexWhere((a) => a.name == name);
    if (idx >= 0) {
      _blockedApps[idx].blockDuringFocus = !_blockedApps[idx].blockDuringFocus;
      unawaited(_persist());
      notifyListeners();
    }
  }

  void mergePickedPackages(List<String> packages) {
    var changed = false;
    for (final pkg in packages) {
      final clean = pkg.trim();
      if (clean.isEmpty) continue;
      final idx = _blockedApps.indexWhere((a) => a.packageName == clean);
      if (idx >= 0) {
        if (!_blockedApps[idx].isBlocked) {
          _blockedApps[idx].isBlocked = true;
          _blockedApps[idx].blockDuringFocus = true;
          changed = true;
        }
      } else {
        final parts = clean.split('.');
        final rawName = parts.isNotEmpty ? parts.last : clean;
        final label = rawName.isEmpty
            ? clean
            : '${rawName[0].toUpperCase()}${rawName.substring(1)}';
        _blockedApps.add(BlockedApp(
          name: label,
          packageName: clean,
          isBlocked: true,
          blockDuringFocus: true,
        ));
        changed = true;
      }
    }
    if (changed) {
      unawaited(_persist());
      notifyListeners();
    }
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

  void toggleAutoStartBreak() {
    _autoStartBreak = !_autoStartBreak;
    unawaited(_persist());
    notifyListeners();
  }

  void toggleAutoStartFocus() {
    _autoStartFocus = !_autoStartFocus;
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
