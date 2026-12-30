import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/firebase_config.dart';
import '../services/mobile_device_verifier.dart';

class CloudAuthUser {
  final String uid;
  final String email;
  final String displayName;
  final String idToken;
  final String refreshToken;
  final int expiresAtMs;

  const CloudAuthUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.idToken,
    required this.refreshToken,
    required this.expiresAtMs,
  });

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'email': email,
        'displayName': displayName,
        'idToken': idToken,
        'refreshToken': refreshToken,
        'expiresAtMs': expiresAtMs,
      };

  factory CloudAuthUser.fromJson(Map<String, dynamic> j) => CloudAuthUser(
        uid: (j['uid'] ?? '').toString(),
        email: (j['email'] ?? '').toString(),
        displayName: (j['displayName'] ?? '').toString(),
        idToken: (j['idToken'] ?? '').toString(),
        refreshToken: (j['refreshToken'] ?? '').toString(),
        expiresAtMs: (j['expiresAtMs'] is num) ? (j['expiresAtMs'] as num).toInt() : 0,
      );
}

class CloudDesktopPeer {
  final String deviceId;
  final String deviceName;
  final String platform;
  final String lanIp;
  final int lanPort;
  final String lanToken;
  final List<String> desktopInstalledApps;
  final int lastSeenAgoSecs;
  final bool online;

  const CloudDesktopPeer({
    required this.deviceId,
    required this.deviceName,
    required this.platform,
    required this.lanIp,
    required this.lanPort,
    required this.lanToken,
    required this.desktopInstalledApps,
    required this.lastSeenAgoSecs,
    required this.online,
  });
}

/// Manages Firebase Auth, Firebase Analytics (GA4 Measurement Protocol + Firestore presence),
/// Genuine Android Mobile Verification, and Same-Account Cloud Pairing with SDOES Desktop.
class CloudAuthProvider extends ChangeNotifier {
  static const _sessionKey = 'sdes_mobile_firebase_session_v1';
  static const _deviceIdKey = 'sdes_mobile_cloud_device_id_v1';

  SDESFirebaseConfig _config = const SDESFirebaseConfig();
  CloudAuthUser? _user;
  MobileDeviceAttestation? _attestation;
  CloudDesktopPeer? _connectedDesktop;
  bool _authLoading = false;
  bool _syncing = false;
  String? _error;
  DateTime? _lastSyncAt;
  String _deviceId = 'mobile_android';
  Timer? _pollTimer;

  List<Map<String, String>> Function()? _downloadedAppsGetter;
  bool Function()? _blockingActiveGetter;

  SDESFirebaseConfig get config => _config;
  bool get isConfigured => _config.isConfigured;
  CloudAuthUser? get user => _user;
  bool get isSignedIn => _user != null;
  MobileDeviceAttestation? get attestation => _attestation;
  CloudDesktopPeer? get connectedDesktop => _connectedDesktop;
  bool get isCloudDesktopConnected => _connectedDesktop != null && _connectedDesktop!.online;
  bool get authLoading => _authLoading;
  bool get syncing => _syncing;
  String? get error => _error;
  DateTime? get lastSyncAt => _lastSyncAt;
  List<String> get cloudDesktopApps => _connectedDesktop?.desktopInstalledApps ?? const [];

  void bindLocalDataSources({
    required List<Map<String, String>> Function() downloadedAppsGetter,
    required bool Function() blockingActiveGetter,
  }) {
    _downloadedAppsGetter = downloadedAppsGetter;
    _blockingActiveGetter = blockingActiveGetter;
  }

  Future<void> init() async {
    _config = await SDESFirebaseConfigStore.loadEffective();
    _attestation = await MobileDeviceVerifier.verifyThisDevice();

    final prefs = await SharedPreferences.getInstance();
    _deviceId = prefs.getString(_deviceIdKey) ??
        'mobile_${Random().nextInt(999999).toString().padLeft(6, '0')}';
    await prefs.setString(_deviceIdKey, _deviceId);

    final rawSession = prefs.getString(_sessionKey);
    if (rawSession != null && rawSession.isNotEmpty) {
      try {
        final parsed = CloudAuthUser.fromJson(jsonDecode(rawSession) as Map<String, dynamic>);
        if (parsed.uid.isNotEmpty && parsed.refreshToken.isNotEmpty) {
          _user = parsed;
        }
      } catch (_) {}
    }

    notifyListeners();
    if (isConfigured) {
      unawaited(trackEvent('app_open', {'platform': 'android'}));
      if (_user != null) {
        _startLoop();
      }
    }
  }

  Future<bool> saveConfigSnippet(String snippet) async {
    final parsed = SDESFirebaseConfig.parseSnippet(snippet);
    if (parsed == null) {
      _error = 'Could not find apiKey and projectId in that Firebase snippet.';
      notifyListeners();
      return false;
    }
    await SDESFirebaseConfigStore.saveRuntime(parsed);
    _config = parsed;
    _error = null;
    notifyListeners();
    unawaited(trackEvent('firebase_config_loaded', {'platform': 'android'}));
    if (_user != null) {
      _startLoop();
    }
    return true;
  }

  Future<void> refreshAttestation() async {
    _attestation = await MobileDeviceVerifier.verifyThisDevice();
    notifyListeners();
  }

  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    String displayName = '',
  }) async {
    if (!isConfigured) {
      _error = 'Add your Firebase API keys first.';
      notifyListeners();
      return false;
    }
    _authLoading = true;
    _error = null;
    notifyListeners();

    try {
      final resp = await http
          .post(
            Uri.parse(
              'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=${Uri.encodeComponent(_config.apiKey)}',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode != 200) {
        _error = _friendlyError(data['error']?['message']?.toString() ?? 'Sign-up failed');
        _authLoading = false;
        notifyListeners();
        return false;
      }

      final expiresSec = int.tryParse(data['expiresIn']?.toString() ?? '3600') ?? 3600;
      _user = CloudAuthUser(
        uid: (data['localId'] ?? '').toString(),
        email: (data['email'] ?? email.trim()).toString(),
        displayName: displayName.trim().isNotEmpty ? displayName.trim() : email.split('@').first,
        idToken: (data['idToken'] ?? '').toString(),
        refreshToken: (data['refreshToken'] ?? '').toString(),
        expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expiresSec * 1000) - 60000,
      );
      await _persistSession(_user);
      _authLoading = false;
      notifyListeners();
      unawaited(trackEvent('sign_up', {'method': 'email', 'platform': 'android'}));
      _startLoop();
      return true;
    } catch (e) {
      _error = 'Network error during sign-up: $e';
      _authLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (!isConfigured) {
      _error = 'Add your Firebase API keys first.';
      notifyListeners();
      return false;
    }
    _authLoading = true;
    _error = null;
    notifyListeners();

    try {
      final resp = await http
          .post(
            Uri.parse(
              'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=${Uri.encodeComponent(_config.apiKey)}',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'email': email.trim(),
              'password': password,
              'returnSecureToken': true,
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      if (resp.statusCode != 200) {
        _error = _friendlyError(data['error']?['message']?.toString() ?? 'Sign-in failed');
        _authLoading = false;
        notifyListeners();
        return false;
      }

      final expiresSec = int.tryParse(data['expiresIn']?.toString() ?? '3600') ?? 3600;
      _user = CloudAuthUser(
        uid: (data['localId'] ?? '').toString(),
        email: (data['email'] ?? email.trim()).toString(),
        displayName: (data['displayName']?.toString().isNotEmpty == true)
            ? data['displayName'].toString()
            : email.split('@').first,
        idToken: (data['idToken'] ?? '').toString(),
        refreshToken: (data['refreshToken'] ?? '').toString(),
        expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expiresSec * 1000) - 60000,
      );
      await _persistSession(_user);
      _authLoading = false;
      notifyListeners();
      unawaited(trackEvent('login', {'method': 'email', 'platform': 'android'}));
      _startLoop();
      return true;
    } catch (e) {
      _error = 'Network error during sign-in: $e';
      _authLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _stopLoop();
    _user = null;
    _connectedDesktop = null;
    _error = null;
    await _persistSession(null);
    notifyListeners();
  }

  Future<void> trackEvent(String name, Map<String, dynamic> params) async {
    if (_config.measurementId.isEmpty || _config.analyticsApiSecret.isEmpty) return;
    try {
      await http
          .post(
            Uri.parse(
              'https://www.google-analytics.com/mp/collect?measurement_id=${Uri.encodeComponent(_config.measurementId)}&api_secret=${Uri.encodeComponent(_config.analyticsApiSecret)}',
            ),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'client_id': _deviceId,
              if (_user != null) 'user_id': _user!.uid,
              'events': [
                {
                  'name': name,
                  'params': {
                    'app_name': 'SDOES',
                    'device_role': 'mobile',
                    ...params,
                  },
                }
              ],
            }),
          )
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  bool _enabled = true;
  void setSyncEnabled(bool enabled) {
    if (_enabled==enabled) return;
    _enabled=enabled;
    if(!enabled) {
      _stopLoop();
    } else if (isSignedIn) {
      _startLoop();
    }
  }

  void _startLoop() {
    if (!_enabled) return;
    _stopLoop();
    unawaited(syncCloudNow());
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) {
      unawaited(syncCloudNow());
    });
  }

  void _stopLoop() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<CloudAuthUser?> _ensureFreshToken() async {
    final u = _user;
    if (u == null || !isConfigured) return null;
    if (DateTime.now().millisecondsSinceEpoch < u.expiresAtMs) return u;
    try {
      final resp = await http
          .post(
            Uri.parse(
              'https://securetoken.googleapis.com/v1/token?key=${Uri.encodeComponent(_config.apiKey)}',
            ),
            headers: {'Content-Type': 'application/x-www-form-urlencoded'},
            body: 'grant_type=refresh_token&refresh_token=${Uri.encodeComponent(u.refreshToken)}',
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) {
        if (resp.statusCode == 400 || resp.statusCode == 401) {
          await signOut();
        }
        return null;
      }
      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final expSec = int.tryParse(data['expires_in']?.toString() ?? '3600') ?? 3600;
      _user = CloudAuthUser(
        uid: u.uid,
        email: u.email,
        displayName: u.displayName,
        idToken: (data['id_token'] ?? u.idToken).toString(),
        refreshToken: (data['refresh_token'] ?? u.refreshToken).toString(),
        expiresAtMs: DateTime.now().millisecondsSinceEpoch + (expSec * 1000) - 60000,
      );
      await _persistSession(_user);
      return _user;
    } catch (_) {
      return u;
    }
  }

  Future<void> syncCloudNow() async {
    if (!_enabled || !isConfigured || _syncing) return;
    final session = await _ensureFreshToken();
    if (session == null) return;

    _syncing = true;
    try {
      _attestation ??= await MobileDeviceVerifier.verifyThisDevice();
      final att = _attestation!;
      final apps = _downloadedAppsGetter?.call() ?? const <Map<String, String>>[];
      final blocking = _blockingActiveGetter?.call() ?? false;
      final nowIso = DateTime.now().toUtc().toIso8601String();
      final base =
          'https://firestore.googleapis.com/v1/projects/${Uri.encodeComponent(_config.projectId)}/databases/(default)/documents';
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${session.idToken}',
      };

      // 1. Publish verified Android companion doc under users/{uid}/devices/{deviceId}
      await http
          .patch(
            Uri.parse(
              '$base/users/${Uri.encodeComponent(session.uid)}/devices/${Uri.encodeComponent(_deviceId)}',
            ),
            headers: headers,
            body: jsonEncode({
              'fields': {
                'deviceId': {'stringValue': _deviceId},
                'deviceType': {'stringValue': 'mobile'},
                'platform': {'stringValue': 'android'},
                'deviceName': {'stringValue': att.displayName},
                'email': {'stringValue': session.email},
                'blockingActive': {'booleanValue': blocking},
                'downloadedAppsJson': {'stringValue': jsonEncode(apps)},
                'mobileVerificationJson': {'stringValue': jsonEncode(att.toJson())},
                'lastSeenIso': {'stringValue': nowIso},
              }
            }),
          )
          .timeout(const Duration(seconds: 10));

      // 2. Active-user heartbeat for analytics count
      await http
          .patch(
            Uri.parse('$base/sdes_active_sessions/${Uri.encodeComponent(session.uid)}'),
            headers: headers,
            body: jsonEncode({
              'fields': {
                'uid': {'stringValue': session.uid},
                'platform': {'stringValue': 'android'},
                'lastActiveIso': {'stringValue': nowIso},
              }
            }),
          )
          .timeout(const Duration(seconds: 6))
          .catchError((_) => http.Response('', 200));

      // 3. Read Desktop peers under users/{uid}/devices
      final listResp = await http
          .get(
            Uri.parse('$base/users/${Uri.encodeComponent(session.uid)}/devices'),
            headers: {'Authorization': 'Bearer ${session.idToken}'},
          )
          .timeout(const Duration(seconds: 10));

      if (listResp.statusCode == 200) {
        final body = jsonDecode(listResp.body) as Map<String, dynamic>;
        final docs = (body['documents'] as List<dynamic>?) ?? const [];
        CloudDesktopPeer? bestDesktop;
        for (final doc in docs) {
          if (doc is! Map<String, dynamic>) continue;
          final fields = (doc['fields'] as Map<String, dynamic>?) ?? const {};
          final devType = fields['deviceType']?['stringValue']?.toString() ?? '';
          if (devType != 'desktop') continue;

          final lastSeenStr = fields['lastSeenIso']?['stringValue']?.toString() ?? '';
          final lastSeen = DateTime.tryParse(lastSeenStr);
          final agoSecs = lastSeen != null
              ? DateTime.now().toUtc().difference(lastSeen.toUtc()).inSeconds.clamp(0, 999999)
              : 9999;
          final online = agoSecs <= 60;

          List<String> desktopApps = const [];
          try {
            final decoded = jsonDecode(
              fields['installedAppsJson']?['stringValue']?.toString() ?? '[]',
            );
            if (decoded is List) {
              desktopApps = decoded.map((e) => e.toString()).toList();
            }
          } catch (_) {}

          final peer = CloudDesktopPeer(
            deviceId: fields['deviceId']?['stringValue']?.toString() ?? 'desktop',
            deviceName: fields['deviceName']?['stringValue']?.toString() ?? 'SDOES Desktop',
            platform: fields['platform']?['stringValue']?.toString() ?? 'desktop',
            lanIp: fields['lanIp']?['stringValue']?.toString() ?? '',
            lanPort: int.tryParse(fields['lanPort']?['integerValue']?.toString() ?? '4721') ?? 4721,
            lanToken: fields['lanToken']?['stringValue']?.toString() ?? '',
            desktopInstalledApps: desktopApps,
            lastSeenAgoSecs: agoSecs,
            online: online,
          );
          if (bestDesktop == null || (peer.online && !bestDesktop.online) || peer.lastSeenAgoSecs < bestDesktop.lastSeenAgoSecs) {
            bestDesktop = peer;
          }
        }
        _connectedDesktop = bestDesktop;
        _lastSyncAt = DateTime.now();
        _error = null;
      } else {
        _error = 'Firestore HTTP ${listResp.statusCode}: check Firestore rules for users/{uid}/devices.';
      }
    } catch (e) {
      _error = 'Cloud sync error: $e';
    } finally {
      _syncing = false;
      notifyListeners();
    }
  }

  Future<void> _persistSession(CloudAuthUser? u) async {
    final prefs = await SharedPreferences.getInstance();
    if (u == null) {
      await prefs.remove(_sessionKey);
    } else {
      await prefs.setString(_sessionKey, jsonEncode(u.toJson()));
    }
  }

  String _friendlyError(String code) {
    switch (code) {
      case 'EMAIL_EXISTS':
        return 'Account already exists. Switch to Sign In.';
      case 'INVALID_LOGIN_CREDENTIALS':
      case 'INVALID_PASSWORD':
      case 'EMAIL_NOT_FOUND':
        return 'Invalid email or password.';
      case 'WEAK_PASSWORD':
        return 'Password must be at least 6 characters.';
      case 'OPERATION_NOT_ALLOWED':
        return 'Enable Email/Password in Firebase Console → Authentication.';
      default:
        return code;
    }
  }

  @override
  void dispose() {
    _stopLoop();
    super.dispose();
  }
}
