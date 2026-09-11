import 'package:flutter/foundation.dart';
import '../services/system_permissions.dart';

/// Kept for backwards compatibility.
/// Delegates to SystemPermissions (MethodChannel, no extra pub deps).
class DeviceAdminProvider extends ChangeNotifier {
  bool _isDeviceAdmin = false;
  bool _isRequesting = false;

  bool get isDeviceAdmin => _isDeviceAdmin;
  bool get isRequesting => _isRequesting;

  DeviceAdminProvider() {
    refresh();
  }

  Future<void> refresh() async {
    try {
      _isDeviceAdmin = await SystemPermissions.checkDeviceAdmin();
      notifyListeners();
    } catch (_) {}
  }

  Future<void> requestDeviceAdmin() async {
    if (_isRequesting) return;
    _isRequesting = true;
    notifyListeners();
    try {
      await SystemPermissions.requestDeviceAdmin();
      // Re-check after user returns from system screen.
      await Future.delayed(const Duration(seconds: 1));
      await refresh();
    } finally {
      _isRequesting = false;
      notifyListeners();
    }
  }

  Future<void> enableDeviceAdmin() => requestDeviceAdmin();
}
