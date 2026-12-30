import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class DesktopPairingCredentials {
  final String host;
  final int port;
  final String token;
  final String desktopName;

  const DesktopPairingCredentials({
    required this.host,
    this.port = 4721,
    required this.token,
    this.desktopName = 'SDOES Desktop',
  });

  String get address => '$host:$port';
  bool get isValid => host.trim().isNotEmpty && token.trim().isNotEmpty && port > 0;
}

class DesktopSyncedBlock {
  final String id;
  final String title;
  final String startTime12h;
  final String endTime12h;
  final String deviceMode;
  final List<String> allowedApps;
  final List<String> allowedWebsites;
  final List<String> mobileAllowedApps;
  final bool isCompleted;

  const DesktopSyncedBlock({
    required this.id,
    required this.title,
    required this.startTime12h,
    required this.endTime12h,
    this.deviceMode = 'both',
    this.allowedApps = const [],
    this.allowedWebsites = const [],
    this.mobileAllowedApps = const [],
    this.isCompleted = false,
  });
}

class DesktopSyncSnapshot {
  final bool isActive;
  final int? scheduleId;
  final String? taskName;
  final String? startedAt;
  final int? endTimeMs;
  final String deviceMode;
  final List<String> mobileAllowedApps;
  final List<DesktopSyncedBlock> todaySchedule;
  final int focusScore;
  final int streak;
  final int violations;
  final String desktopName;
  final List<String> desktopInstalledApps;

  const DesktopSyncSnapshot({
    required this.isActive,
    this.scheduleId,
    this.taskName,
    this.startedAt,
    this.endTimeMs,
    this.deviceMode = 'both',
    this.mobileAllowedApps = const [],
    this.todaySchedule = const [],
    this.focusScore = 0,
    this.streak = 0,
    this.violations = 0,
    this.desktopName = 'SDOES Desktop',
    this.desktopInstalledApps = const [],
  });
}

class DesktopSyncResult {
  final bool ok;
  final DesktopSyncSnapshot? snapshot;
  final String? error;
  final int? statusCode;

  const DesktopSyncResult({
    required this.ok,
    this.snapshot,
    this.error,
    this.statusCode,
  });
}

/// Real LAN HTTP client connecting SDOES Android to SDOES Desktop (:4721).
class DesktopSyncService {
  static const Duration _timeout = Duration(seconds: 4);

  /// Parses all supported QR / manual pairing payloads:
  /// 1. `sdes://pair?host=192.168.1.5&port=4721&token=abc&name=MyPC`
  /// 2. `http://192.168.1.5:4721/api/mobile-sync?token=abc`
  /// 3. `{"ip":"192.168.1.5","port":4721,"token":"abc"}`
  static DesktopPairingCredentials? parsePairingPayload(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;

    // Format 1 & 2: URI (`sdes://pair?...` or `http://...`)
    if (trimmed.startsWith('sdes://') ||
        trimmed.startsWith('http://') ||
        trimmed.startsWith('https://')) {
      try {
        final uri = Uri.parse(trimmed);
        if (uri.scheme == 'sdes') {
          final host = (uri.queryParameters['host'] ?? uri.queryParameters['ip'] ?? '').trim();
          final port = int.tryParse(uri.queryParameters['port'] ?? '4721') ?? 4721;
          final token = (uri.queryParameters['token'] ?? '').trim();
          final name = (uri.queryParameters['name'] ?? 'SDOES Desktop').trim();
          if (host.isNotEmpty && token.isNotEmpty) {
            return DesktopPairingCredentials(
              host: host,
              port: port,
              token: token,
              desktopName: name.isEmpty ? 'SDOES Desktop' : name,
            );
          }
        } else {
          final host = uri.host.trim();
          final port = uri.hasPort ? uri.port : 4721;
          final token = (uri.queryParameters['token'] ?? '').trim();
          if (host.isNotEmpty && token.isNotEmpty) {
            return DesktopPairingCredentials(host: host, port: port, token: token);
          }
        }
      } catch (_) {}
    }

    // Format 3: JSON payload
    if (trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          final host = (decoded['ip'] ?? decoded['host'] ?? decoded['localIp'] ?? '')
              .toString()
              .trim();
          final port = int.tryParse((decoded['port'] ?? 4721).toString()) ?? 4721;
          final token = (decoded['token'] ?? '').toString().trim();
          final name = (decoded['desktopName'] ?? decoded['name'] ?? 'SDOES Desktop')
              .toString()
              .trim();
          if (host.isNotEmpty && token.isNotEmpty) {
            return DesktopPairingCredentials(
              host: host,
              port: port,
              token: token,
              desktopName: name.isEmpty ? 'SDOES Desktop' : name,
            );
          }
        }
      } catch (_) {}
    }

    return null;
  }

  /// Converts Desktop's 24h "HH:mm" (or already-12h "h:mm a") string to "h:mm a".
  static String formatDesktopTimeTo12h(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '9:00 AM';
    try {
      // Already 12h?
      final parsed12 = DateFormat('h:mm a').parseStrict(s);
      return DateFormat('h:mm a').format(parsed12);
    } catch (_) {}
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s);
    if (m != null) {
      final h = int.parse(m.group(1)!).clamp(0, 23);
      final min = int.parse(m.group(2)!).clamp(0, 59);
      final dt = DateTime(2026, 1, 1, h, min);
      return DateFormat('h:mm a').format(dt);
    }
    return s;
  }

  /// Step 1 of pairing: probe `/health` to verify LAN reachability before auth.
  static Future<(bool ok, String? desktopName, String? error)> checkHealth(
    String host,
    int port,
  ) async {
    try {
      final uri = Uri.http('$host:$port','/health');
      final res = await http.get(uri).timeout(_timeout);
      if (res.statusCode == 200) {
        String? name;
        try {
          final decoded = jsonDecode(res.body);
          if (decoded is Map<String, dynamic> && decoded['deviceName'] != null) {
            name = decoded['deviceName'].toString();
          }
        } catch (_) {
          // Plain "ok" response from older desktop build is still valid
        }
        return (true, name, null);
      }
      return (false, null, 'Desktop returned HTTP ${res.statusCode}.');
    } on TimeoutException {
      return (
        false,
        null,
        'Timed out reaching $host:$port. Check both devices are on the same Wi-Fi and port $port is allowed in Windows/Linux firewall.'
      );
    } on SocketException catch (e) {
      return (
        false,
        null,
        'Cannot reach $host:$port (${e.message}). Ensure SDOES Desktop is open on the same Wi-Fi network.'
      );
    } catch (e) {
      return (false, null, 'Connection failed: $e');
    }
  }

  /// Sends live heartbeat + fetches latest Desktop focus state, schedule, and telemetry.
  static Future<DesktopSyncResult> heartbeatAndSync(
    DesktopPairingCredentials creds, {
    String deviceName = 'Android Phone',
    bool blockingActive = false,
    int newViolations = 0,
    String? blockedAppTarget,
    List<Map<String, String>>? installedApps,
  }) async {
    final headers = <String, String>{
      'Authorization': 'Bearer ${creds.token}',
      'Content-Type': 'application/json',
    };

    try {
      final hbUri = Uri.parse('http://${creds.host}:${creds.port}/api/mobile-heartbeat');
      final res = await http
          .post(
            hbUri,
            headers: headers,
            body: jsonEncode({
              'deviceName': deviceName,
              'blockingActive': blockingActive,
              'newViolations': newViolations,
              if (blockedAppTarget != null) 'blockedAppTarget': blockedAppTarget,
              if (installedApps != null) 'installedApps': installedApps,
            }),
          )
          .timeout(_timeout);

      if (res.statusCode == 404 || res.statusCode == 405) {
        // Fallback for older desktop build exposing only GET /api/mobile-sync
        return await _legacyGetSync(creds);
      }
      if (res.statusCode == 401) {
        return const DesktopSyncResult(
          ok: false,
          statusCode: 401,
          error: 'Invalid pairing token (401). Re-scan the QR code on SDOES Desktop.',
        );
      }
      if (res.statusCode != 200) {
        return DesktopSyncResult(
          ok: false,
          statusCode: res.statusCode,
          error: 'Desktop sync failed (HTTP ${res.statusCode}).',
        );
      }

      final snap = _parseSnapshot(jsonDecode(res.body) as Map<String, dynamic>, creds.desktopName);
      return DesktopSyncResult(ok: true, snapshot: snap, statusCode: 200);
    } on TimeoutException {
      return DesktopSyncResult(
        ok: false,
        error: 'Timed out syncing with ${creds.address}.',
      );
    } on SocketException {
      return DesktopSyncResult(
        ok: false,
        error: 'Desktop offline or unreachable on ${creds.address}.',
      );
    } catch (e) {
      return DesktopSyncResult(ok: false, error: 'Sync error: $e');
    }
  }

  static Future<DesktopSyncResult> _legacyGetSync(DesktopPairingCredentials creds) async {
    try {
      final uri = Uri.parse('http://${creds.host}:${creds.port}/api/mobile-sync');
      final res = await http.get(
        uri,
        headers: {'Authorization': 'Bearer ${creds.token}'},
      ).timeout(_timeout);
      if (res.statusCode == 401) {
        return const DesktopSyncResult(
          ok: false,
          statusCode: 401,
          error: 'Invalid pairing token (401). Re-scan the QR code on SDOES Desktop.',
        );
      }
      if (res.statusCode != 200) {
        return DesktopSyncResult(
          ok: false,
          statusCode: res.statusCode,
          error: 'Desktop sync failed (HTTP ${res.statusCode}).',
        );
      }
      final snap = _parseSnapshot(jsonDecode(res.body) as Map<String, dynamic>, creds.desktopName);
      return DesktopSyncResult(ok: true, snapshot: snap, statusCode: 200);
    } catch (e) {
      return DesktopSyncResult(ok: false, error: 'Sync error: $e');
    }
  }

  /// Pushes an AI-imported schedule from Android directly to the paired Desktop PC.
  static Future<DesktopSyncResult> pushAiScheduleToDesktop(
    DesktopPairingCredentials creds,
    List<Map<String, dynamic>> blocks, {
    bool replaceToday = true,
  }) async {
    try {
      final uri = Uri.parse('http://${creds.host}:${creds.port}/api/mobile-import-schedule');
      final res = await http
          .post(
            uri,
            headers: {
              'Authorization': 'Bearer ${creds.token}',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({
              'blocks': blocks,
              'replaceToday': replaceToday,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (res.statusCode == 200) {
        final snap = _parseSnapshot(jsonDecode(res.body) as Map<String, dynamic>, creds.desktopName);
        return DesktopSyncResult(ok: true, snapshot: snap, statusCode: 200);
      }
      return DesktopSyncResult(
        ok: false,
        statusCode: res.statusCode,
        error: 'Desktop rejected schedule import (HTTP ${res.statusCode}).',
      );
    } catch (e) {
      return DesktopSyncResult(ok: false, error: 'Could not push schedule to Desktop: $e');
    }
  }

  static DesktopSyncSnapshot _parseSnapshot(Map<String, dynamic> j, String fallbackName) {
    final rawBlocks = (j['todaySchedule'] as List?) ?? const [];
    final schedule = <DesktopSyncedBlock>[];
    for (final item in rawBlocks) {
      if (item is! Map) continue;
      final m = Map<String, dynamic>.from(item);
      final status = (m['status'] ?? 'scheduled').toString().toLowerCase();
      if (status == 'deleted') continue;
      final tick = (m['tick_status'] ?? 'pending').toString().toLowerCase();
      schedule.add(DesktopSyncedBlock(
        id: 'desktop_${m['id'] ?? DateTime.now().millisecondsSinceEpoch}',
        title: (m['task_name'] ?? 'Focus Session').toString(),
        startTime12h: formatDesktopTimeTo12h((m['start_time'] ?? '09:00').toString()),
        endTime12h: formatDesktopTimeTo12h((m['end_time'] ?? '10:00').toString()),
        deviceMode: (m['device_mode'] ?? 'both').toString(),
        allowedApps: ((m['permitted_apps'] as List?) ?? const []).map((e) => e.toString()).toList(),
        allowedWebsites:
            ((m['permitted_urls'] as List?) ?? const []).map((e) => e.toString()).toList(),
        mobileAllowedApps:
            ((m['mobile_allowed_apps'] as List?) ?? const []).map((e) => e.toString()).toList(),
        isCompleted: tick == 'done' || status == 'completed',
      ));
    }

    return DesktopSyncSnapshot(
      isActive: j['isActive'] == true,
      scheduleId: j['scheduleId'] is int ? j['scheduleId'] as int : null,
      taskName: j['taskName']?.toString(),
      startedAt: j['startedAt']?.toString(),
      endTimeMs: j['endTimeMs'] is int ? j['endTimeMs'] as int : null,
      deviceMode: (j['deviceMode'] ?? 'both').toString(),
      mobileAllowedApps:
          ((j['mobileAllowedApps'] as List?) ?? const []).map((e) => e.toString()).toList(),
      todaySchedule: schedule,
      focusScore: (j['focusScore'] is num) ? (j['focusScore'] as num).toInt() : 0,
      streak: (j['streak'] is num) ? (j['streak'] as num).toInt() : 0,
      violations: (j['violations'] is num) ? (j['violations'] as num).toInt() : 0,
      desktopName: (j['desktopName']?.toString().trim().isNotEmpty ?? false)
          ? j['desktopName'].toString().trim()
          : fallbackName,
      desktopInstalledApps:
          ((j['desktopInstalledApps'] as List?) ?? const []).map((e) => e.toString()).toList(),
    );
  }
}
