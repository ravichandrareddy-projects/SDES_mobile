import 'package:flutter/services.dart';

/// Single bridge for all Regain-style system access.
/// Native side: MainActivity PERMISSIONS_CHANNEL = "com.sdes.focus/permissions"
/// Each open* method is 1-click: it launches the exact Android settings page.
class SystemPermissions {
  static const MethodChannel _ch =
      MethodChannel('com.sdes.focus/permissions');

  static Future<bool> _check(String method) async {
    try {
      final v = await _ch.invokeMethod<bool>(method);
      return v ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _open(String method) async {
    try {
      await _ch.invokeMethod(method);
    } catch (_) {}
  }

  // Notification listener (Regain reads notifications)
  static Future<bool> checkNotificationAccess() =>
      _check('checkNotificationAccess');
  static Future<void> openNotificationAccess() =>
      _open('openNotificationAccess');

  // Overlay / draw over other apps (floating bubble, block overlay)
  static Future<bool> checkOverlay() => _check('checkOverlay');
  static Future<void> openOverlay() => _open('openOverlay');

  // Accessibility (BlockerService - app blocking)
  static Future<bool> checkAccessibility() =>
      _check('checkAccessibility');
  static Future<void> openAccessibility() =>
      _open('openAccessibility');

  // Device admin (anti-uninstall, like RegainDeviceAdminReceiver)
  static Future<bool> checkDeviceAdmin() => _check('checkDeviceAdmin');
  static Future<void> requestDeviceAdmin() =>
      _open('requestDeviceAdmin');

  // Battery optimization exemption (keep enforcement alive)
  static Future<bool> checkBatteryOptimization() =>
      _check('checkBatteryOptimization');
  static Future<void> openBatteryOptimization() =>
      _open('openBatteryOptimization');

  // Exact alarms (Android 12+ schedule)
  static Future<bool> checkExactAlarm() => _check('checkExactAlarm');
  static Future<void> openExactAlarm() => _open('openExactAlarm');

  // Usage access (app usage stats)
  static Future<bool> checkUsageAccess() => _check('checkUsageAccess');
  static Future<void> openUsageAccess() => _open('openUsageAccess');

  // App info page — deterministic fallback when a runtime dialog was
  // permanently denied (system won't show it again). 1 tap guaranteed.
  static Future<void> openAppSettings() => _open('openAppSettings');

  static Future<Map<String, bool>> checkAll() async {
    final results = await Future.wait([
      checkNotificationAccess(),
      checkOverlay(),
      checkAccessibility(),
      checkDeviceAdmin(),
      checkBatteryOptimization(),
      checkExactAlarm(),
      checkUsageAccess(),
    ]);
    return {
      'notification': results[0],
      'overlay': results[1],
      'accessibility': results[2],
      'deviceAdmin': results[3],
      'battery': results[4],
      'exactAlarm': results[5],
      'usage': results[6],
    };
  }
}
