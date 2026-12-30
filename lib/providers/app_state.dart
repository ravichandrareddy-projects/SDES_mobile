import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/desktop_sync_service.dart';

typedef DesktopSnapshotCallback = void Function(DesktopSyncSnapshot snapshot);

class AppStateProvider extends ChangeNotifier {
  String _currentDate = '';
  String _greeting = 'Good Morning';
  bool _isSynced = false;
  int _disciplineScore = 0;
  int _streak = 0;
  int _violations = 0;
  int _pendingViolationsToPush = 0;
  String _syncStatus = 'OFFLINE';

  // Persisted Desktop Pairing State
  String _host = '';
  int _port = 4721;
  String _token = '';
  String _desktopName = 'SDOES Desktop';
  bool _isConnected = false;
  bool _isSyncing = false;
  String? _lastError;
  DateTime? _lastSyncAt;
  List<String> _desktopInstalledApps = [];

  Timer? _syncTimer;
  int _consecutiveFailures = 0;
  DesktopSnapshotCallback? _onSnapshot;
  bool Function()? _isBlockingProvider;
  List<Map<String, String>> Function()? _mobileAppsProvider;

  String get greeting => _greeting;
  int get disciplineScore => _disciplineScore;
  int get streak => _streak;
  int get violations => _violations;
  String get syncStatus => _syncStatus;
  bool get isConnected => _isConnected;
  bool get isSyncing => _isSyncing;
  String get serverIp => _host.isEmpty ? '' : '$_host:$_port';
  String get host => _host;
  int get port => _port;
  String get token => _token;
  String get desktopName => _desktopName;
  bool get isPaired => _host.isNotEmpty && _token.isNotEmpty;
  bool get isSynced => _isSynced;
  String get currentDate => _currentDate;
  String? get lastError => _lastError;
  DateTime? get lastSyncAt => _lastSyncAt;
  List<String> get desktopInstalledApps => List.unmodifiable(_desktopInstalledApps);

  DesktopPairingCredentials? get credentials => isPaired
      ? DesktopPairingCredentials(
          host: _host,
          port: _port,
          token: _token,
          desktopName: _desktopName,
        )
      : null;

  AppStateProvider() {
    _updateGreeting();
    _updateDate();
  }

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _host = prefs.getString('sdes_desktop_host') ?? '';
    _port = prefs.getInt('sdes_desktop_port') ?? 4721;
    _token = prefs.getString('sdes_desktop_token') ?? '';
    _desktopName = prefs.getString('sdes_desktop_name') ?? 'SDOES Desktop';
    _disciplineScore = prefs.getInt('sdes_discipline_score') ?? 0;
    _streak = prefs.getInt('sdes_streak') ?? 0;
    _violations = prefs.getInt('sdes_violations') ?? 0;
    if (isPaired) {
      _syncStatus = 'RECONNECTING';
    }
    notifyListeners();
  }

  bool _syncEnabled = true;
  int _epoch = 0;
  bool _requestPending = false;
  static const _inactive = DesktopSyncResult(ok: false, error: 'Desktop sync is off.');

  void setSyncEnabled(bool enabled) {
    if (_syncEnabled == enabled) return;
    _syncEnabled = enabled;
    stopLiveSync();
    _isConnected = _isSynced = false;
    _syncStatus = enabled && isPaired ? 'RECONNECTING' : 'OFFLINE';
    _lastError = null;
    if (enabled && isPaired && _onSnapshot != null) startLiveSync();
    notifyListeners();
  }

  void attachSyncCallbacks({
    required DesktopSnapshotCallback onSnapshot,
    required bool Function() isBlocking,
    List<Map<String, String>> Function()? mobileAppsProvider,
  }) {
    _onSnapshot = onSnapshot;
    _isBlockingProvider = isBlocking;
    _mobileAppsProvider = mobileAppsProvider;
    if (isPaired) {
      startLiveSync();
    }
  }

  void _updateGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      _greeting = 'Good Morning';
    } else if (hour < 17) {
      _greeting = 'Good Afternoon';
    } else {
      _greeting = 'Good Evening';
    }
  }

  void _updateDate() {
    final now = DateTime.now();
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    _currentDate = '${days[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  Future<void> _saveStats() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('sdes_discipline_score', _disciplineScore);
    await prefs.setInt('sdes_streak', _streak);
    await prefs.setInt('sdes_violations', _violations);
  }

  Future<void> _savePairing() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('sdes_desktop_host', _host);
    await prefs.setInt('sdes_desktop_port', _port);
    await prefs.setString('sdes_desktop_token', _token);
    await prefs.setString('sdes_desktop_name', _desktopName);
  }

  /// Verifies LAN reachability + token auth, persists pairing, and starts 5s live heartbeat.
  Future<DesktopSyncResult> pairAndConnect(DesktopPairingCredentials creds) async {
    if (!_syncEnabled) return _inactive;
    if (!creds.isValid || creds.port > 65535 || RegExp(r'[\s/@?#]').hasMatch(creds.host)) {
      return const DesktopSyncResult(ok: false, error: 'Check the desktop address and port.');
    }
    stopLiveSync();
    final epoch = _epoch;
    _isSyncing = _requestPending = true;
    _lastError = null;
    notifyListeners();

    // 1. Check /health reachability first for crisp diagnostics
    final (healthOk, discoveredName, healthErr) =
        await DesktopSyncService.checkHealth(creds.host, creds.port);
    if (epoch != _epoch) return _inactive;
    if (!healthOk) {
      _requestPending = false;
      _isSyncing = false;
      _isConnected = false;
      _syncStatus = 'OFFLINE';
      _lastError = healthErr ?? 'Could not reach Desktop on ${creds.address}.';
      notifyListeners();
      return DesktopSyncResult(ok: false, error: _lastError);
    }

    final effectiveCreds = DesktopPairingCredentials(
      host: creds.host,
      port: creds.port,
      token: creds.token,
      desktopName: discoveredName ?? creds.desktopName,
    );

    // 2. Authenticate and perform initial heartbeat sync
    final res = await DesktopSyncService.heartbeatAndSync(
      effectiveCreds,
      blockingActive: _isBlockingProvider?.call() ?? false,
      installedApps: _mobileAppsProvider?.call(),
    );

    if (epoch != _epoch) return _inactive;
    _requestPending = false;
    _isSyncing = false;
    if (res.ok && res.snapshot != null) {
      _host = effectiveCreds.host;
      _port = effectiveCreds.port;
      _token = effectiveCreds.token;
      _desktopName = res.snapshot!.desktopName;
      _consecutiveFailures = 0;
      await _savePairing();
      if (epoch != _epoch) return _inactive;
      _applySnapshot(res.snapshot!);
      startLiveSync();
    } else {
      _isConnected = false;
      _syncStatus = 'AUTH ERROR';
      _lastError = res.error ?? 'Pairing failed.';
      notifyListeners();
    }
    return res;
  }

  void startLiveSync() {
    _syncTimer?.cancel();
    if (!_syncEnabled || !isPaired) return;
    // Trigger immediate sync and poll every 5s (Desktop timeout is 15s)
    unawaited(syncNow());
    _syncTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_consecutiveFailures >= 4) {
        // Light backoff: only retry every other tick when laptop is asleep/off
        if (_consecutiveFailures % 2 == 1) {
          _consecutiveFailures++;
          return;
        }
      }
      unawaited(syncNow(silent: true));
    });
  }

  void stopLiveSync() {
    _epoch++;
    _requestPending = _isSyncing = false;
    _syncTimer?.cancel();
    _syncTimer = null;
  }

  Future<DesktopSyncResult> syncNow({bool silent = false}) async {
    final creds = credentials;
    if (creds == null) {
      return const DesktopSyncResult(ok: false, error: 'Not paired with Desktop yet.');
    }
    if (!_syncEnabled) return _inactive;
    if (_requestPending) {
      return const DesktopSyncResult(ok: false, error: 'Sync already in progress.');
    }

    final epoch = _epoch;
    _requestPending = true;
    if (!silent) {
      _isSyncing = true;
      notifyListeners();
    }

    final pendingV = _pendingViolationsToPush;
    final res = await DesktopSyncService.heartbeatAndSync(
      creds,
      blockingActive: _isBlockingProvider?.call() ?? false,
      newViolations: pendingV,
      installedApps: _mobileAppsProvider?.call(),
    );

    if (epoch != _epoch) return _inactive;
    _requestPending = false;
    _isSyncing = false;
    if (res.ok && res.snapshot != null) {
      if (pendingV > 0) _pendingViolationsToPush -= pendingV;
      _consecutiveFailures = 0;
      _lastError = null;
      _applySnapshot(res.snapshot!);
    } else {
      _consecutiveFailures++;
      if (_consecutiveFailures >= 2 || !silent) {
        _isConnected = false;
        _isSynced = false;
        _syncStatus = res.statusCode == 401 ? 'TOKEN ERR' : 'OFFLINE';
        _lastError = res.error;
        notifyListeners();
      }
    }
    return res;
  }

  void _applySnapshot(DesktopSyncSnapshot snap) {
    _isConnected = true;
    _isSynced = true;
    _syncStatus = 'SYNCED';
    _desktopName = snap.desktopName;
    if (snap.desktopInstalledApps.isNotEmpty) {
      _desktopInstalledApps = snap.desktopInstalledApps;
    }
    _lastSyncAt = DateTime.now();
    _lastError = null;
    if (snap.focusScore > 0 || _disciplineScore == 0) {
      _disciplineScore = snap.focusScore.clamp(0, 100);
    }
    if (snap.streak > _streak) {
      _streak = snap.streak;
    }
    if (snap.violations > _violations) {
      _violations = snap.violations;
    }
    unawaited(_saveStats());
    notifyListeners();
    _onSnapshot?.call(snap);
  }

  Future<void> disconnect() async {
    stopLiveSync();
    _desktopInstalledApps = [];
    _pendingViolationsToPush = 0;
    _host = '';
    _token = '';
    _port = 4721;
    _desktopName = 'SDOES Desktop';
    _isConnected = false;
    _isSynced = false;
    _syncStatus = 'OFFLINE';
    _lastError = null;
    _lastSyncAt = null;
    await _savePairing();
    notifyListeners();
  }

  void completedSession() {
    _disciplineScore = (_disciplineScore + 5).clamp(0, 100);
    _streak++;
    unawaited(_saveStats());
    notifyListeners();
  }

  void setServerIp(String ip) {
    final cleaned = ip.trim();
    if (cleaned.contains(':')) {
      final parts = cleaned.split(':');
      _host = parts[0].trim();
      _port = int.tryParse(parts[1].trim()) ?? 4721;
    } else {
      _host = cleaned;
    }
    notifyListeners();
  }

  void setConnected(bool connected) {
    _isConnected = connected;
    _syncStatus = connected ? 'SYNCED' : 'OFFLINE';
    _isSynced = connected;
    notifyListeners();
  }

  void addViolation() {
    _violations++;
    _pendingViolationsToPush++;
    _disciplineScore = (_disciplineScore - 5).clamp(0, 100);
    unawaited(_saveStats());
    notifyListeners();
  }

  @override
  void dispose() {
    stopLiveSync();
    super.dispose();
  }
}
