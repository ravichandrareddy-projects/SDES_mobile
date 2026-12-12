import 'package:flutter/foundation.dart';
import '../services/system_permissions.dart';

class SystemPermissionsProvider extends ChangeNotifier {
  bool notification = false;
  bool overlay = false;
  bool accessibility = false;
  bool deviceAdmin = false;
  bool battery = false;
  bool exactAlarm = false;
  bool usage = false;
  bool loading = false;

  /// Core 2 Android permissions required for active app blocking.
  bool get blockingReady => overlay && accessibility;

  /// Backwards-compatible alias — reflects essential blocking readiness without
  /// trapping the user behind the stubbed notification-listener service.
  bool get coreReady => blockingReady;

  int get essentialGrantedCount =>
      [accessibility, overlay].where((e) => e).length;
  int get essentialTotalCount => 2;

  int get grantedCount => [
        accessibility,
        overlay,
        battery,
        exactAlarm,
        usage,
        notification,
        deviceAdmin,
      ].where((e) => e).length;
  int get totalCount => 7;

  double get progress => grantedCount / totalCount;

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      final m = await SystemPermissions.checkAll();
      notification = m['notification'] ?? false;
      overlay = m['overlay'] ?? false;
      accessibility = m['accessibility'] ?? false;
      deviceAdmin = m['deviceAdmin'] ?? false;
      battery = m['battery'] ?? false;
      exactAlarm = m['exactAlarm'] ?? false;
      usage = m['usage'] ?? false;
    } catch (_) {}
    loading = false;
    notifyListeners();
  }

  Future<void> openNotification() async => SystemPermissions.openNotificationAccess();
  Future<void> openOverlay() async => SystemPermissions.openOverlay();
  Future<void> openAccessibility() async => SystemPermissions.openAccessibility();
  Future<void> openDeviceAdmin() async => SystemPermissions.requestDeviceAdmin();
  Future<void> openBattery() async => SystemPermissions.openBatteryOptimization();
  Future<void> openExactAlarm() async => SystemPermissions.openExactAlarm();
  Future<void> openUsage() async => SystemPermissions.openUsageAccess();
  Future<void> openAppSettings() async => SystemPermissions.openAppSettings();
}
