import 'package:flutter/foundation.dart';

class BlockedApp {
  final String name;
  final String packageName;
  final String iconType; // 'instagram', 'youtube', etc.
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
}

class SettingsProvider extends ChangeNotifier {
  // App Blocking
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

  // Theme & Display
  bool _darkMode = true;
  bool _ambientAnimations = true;
  bool _hapticFeedback = true;
  double _textScale = 1.0;
  String _notificationStyle = 'minimal'; // 'minimal', 'detailed', 'silent'
  bool _lockscreenCountdown = true;
  bool _maskSensitive = false;

  // Focus Settings
  int _focusDurationMinutes = 90;
  int _breakDurationMinutes = 10;
  int _longBreakMinutes = 30;
  int _sessionsBeforeLongBreak = 4;
  bool _autoStartBreak = false;
  bool _autoStartFocus = false;
  String _enforceLevel = 'strict';

  // Alarm Settings
  String _alarmTone = 'Cyber Pulse';
  bool _vibration = true;
  String _vibratePattern = 'escalating';
  int _snoozeLimit = 1;
  int _snoozeDuration = 5;
  bool _crescendoAlarm = true;
  bool _screenFlash = true;

  // Permissions
  bool _usageAccess = false;
  bool _overlayPermission = false;
  bool _notificationAccess = false;
  bool _batteryOptimization = false;
  bool _alarmPermission = true;

  // Sync
  String _serverIp = '192.168.1.100';
  int _serverPort = 4721;
  bool _autoSync = true;

  // Getters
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

  void toggleAppBlock(String name) {
    final idx = _blockedApps.indexWhere((a) => a.name == name);
    if (idx >= 0) {
      _blockedApps[idx].isBlocked = !_blockedApps[idx].isBlocked;
      notifyListeners();
    }
  }

  void toggleFocusBlock(String name) {
    final idx = _blockedApps.indexWhere((a) => a.name == name);
    if (idx >= 0) {
      _blockedApps[idx].blockDuringFocus = !_blockedApps[idx].blockDuringFocus;
      notifyListeners();
    }
  }

  void setNotificationStyle(String style) { _notificationStyle = style; notifyListeners(); }
  void toggleLockscreenCountdown() { _lockscreenCountdown = !_lockscreenCountdown; notifyListeners(); }
  void toggleMaskSensitive() { _maskSensitive = !_maskSensitive; notifyListeners(); }
  void setFocusDuration(int min) { _focusDurationMinutes = min; notifyListeners(); }
  void setBreakDuration(int min) { _breakDurationMinutes = min; notifyListeners(); }
  void setAlarmTone(String tone) { _alarmTone = tone; notifyListeners(); }
  void toggleVibration() { _vibration = !_vibration; notifyListeners(); }
  void setVibratePattern(String p) { _vibratePattern = p; notifyListeners(); }
  void setSnoozeLimit(int n) { _snoozeLimit = n; notifyListeners(); }
  void toggleCrescendo() { _crescendoAlarm = !_crescendoAlarm; notifyListeners(); }
  void toggleScreenFlash() { _screenFlash = !_screenFlash; notifyListeners(); }
  void toggleUsageAccess() { _usageAccess = !_usageAccess; notifyListeners(); }
  void toggleOverlayPermission() { _overlayPermission = !_overlayPermission; notifyListeners(); }
  void toggleNotificationAccess() { _notificationAccess = !_notificationAccess; notifyListeners(); }
  void toggleBatteryOptimization() { _batteryOptimization = !_batteryOptimization; notifyListeners(); }
  void setServerIp(String ip) { _serverIp = ip; notifyListeners(); }
  void setEnforceLevel(String level) { _enforceLevel = level; notifyListeners(); }
  void toggleAutoStartBreak() { _autoStartBreak = !_autoStartBreak; notifyListeners(); }
  void toggleAutoStartFocus() { _autoStartFocus = !_autoStartFocus; notifyListeners(); }
  void setHapticFeedback(bool v) { _hapticFeedback = v; notifyListeners(); }
  void setAmbientAnimations(bool v) { _ambientAnimations = v; notifyListeners(); }
}
