import 'package:flutter/foundation.dart';
import '../services/system_permissions.dart';

class SystemPermissionsProvider extends ChangeNotifier {
  bool notification = false;
  bool overlay = false;
  bool deviceAdmin = false;
  bool battery = false;
  bool exactAlarm = false;
  bool usage = false;
  bool loading = false;

  /// Core 2 unrestricted Android permissions required for instant app blocking
  /// (Usage Access + Display Over Other Apps — zero Android 13–17 Restricted Settings wall!).
  bool get blockingReady => overlay && usage;

  /// Backwards-compatible alias.
  bool get coreReady => blockingReady;

  int get essentialGrantedCount => [usage, overlay].where((e) => e).length;
  int get essentialTotalCount => 2;

  int get grantedCount => [
        overlay,
        battery,
        exactAlarm,
        usage,
        notification,
        deviceAdmin,
      ].where((e) => e).length;
  int get totalCount => 6;

  double get progress => grantedCount / totalCount;

  Future<void> refresh() async {
    loading = true;
    notifyListeners();
    try {
      final m = await SystemPermissions.checkAll();
      notification = m['notification'] ?? false;
      overlay = m['overlay'] ?? false;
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
  Future<void> openDeviceAdmin() async => SystemPermissions.requestDeviceAdmin();
  Future<void> openBattery() async => SystemPermissions.openBatteryOptimization();
  Future<void> openExactAlarm() async => SystemPermissions.openExactAlarm();
  Future<void> openUsage() async => SystemPermissions.openUsageAccess();
  Future<void> openAppSettings() async => SystemPermissions.openAppSettings();
}
