// Deprecated: notification access is handled natively via
// RegainNotificationListener (NotificationListenerService) +
// SystemPermissions.openNotificationAccess() (1-click settings).
// Kept as a shim so old imports don't break builds.
import '../services/system_permissions.dart';

class NotificationAccess {
  static Future<bool> isEnabled() =>
      SystemPermissions.checkNotificationAccess();
  static Future<void> openSettings() =>
      SystemPermissions.openNotificationAccess();
}
