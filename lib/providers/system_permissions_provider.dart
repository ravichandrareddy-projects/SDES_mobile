import 'package:flutter/foundation.dart';
import '../services/system_permissions.dart';

class SystemPermissionsProvider extends ChangeNotifier {
  bool notification = false;
  bool overlay = false;
  bool accessibility = false;
  bool deviceAdmin = true;
  bool battery = false;
  bool exactAlarm = false;
  bool usage = false;
  bool loading = false;

  int get grantedCount =>
      [notification, overlay, accessibility, battery, exactAlarm, usage]
          .where((e) => e)
          .length;
  int get totalCount => 6;

  double get progress => grantedCount / totalCount;

  bool get coreReady => notification && overlay && accessibility;

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      final m = await SystemPermissions.checkAll();
      notification = m['notification'] ?? false;
      overlay = m['overlay'] ?? false;
      accessibility = m['accessibility'] ?? false;
      deviceAdmin = true;
      battery = m['battery'] ?? false;
      exactAlarm = m['exactAlarm'] ?? false;
      usage = m['usage'] ?? false;
    } catch (_) {}
    loading = false;
    notifyListeners();
  }

  Future<void> openNotification() async {
    await SystemPermissions.openNotificationAccess();
  }

  Future<void> openOverlay() async {
    await SystemPermissions.openOverlay();
  }

  Future<void> openAccessibility() async {
    await SystemPermissions.openAccessibility();
  }

  Future<void> openDeviceAdmin() async {
    await SystemPermissions.requestDeviceAdmin();
  }

  Future<void> openBattery() async {
    await SystemPermissions.openBatteryOptimization();
  }

  Future<void> openExactAlarm() async {
    await SystemPermissions.openExactAlarm();
  }

  Future<void> openUsage() async {
    await SystemPermissions.openUsageAccess();
  }

  Future<void> openAppSettings() async {
    await SystemPermissions.openAppSettings();
  }
}
