import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../services/desktop_sync_service.dart';

class ScheduleBlock {
  final String id;
  String title;
  String category;
  String startTime;
  String endTime;
  String color;
  String blockType;
  String source; // 'local' | 'desktop' | 'ai'
  String deviceMode; // 'laptop_strict' | 'mobile_allowed' | 'both'
  List<String> tasks;
  List<String> blockedApps; // apps blocked during this session
  List<String> allowedApps; // desktop whitelisted apps
  List<String> mobileAllowedApps; // phone package whitelist for this block
  List<String> allowedWebsites; // whitelisted domains/URLs
  List<String> allowedFiles; // whitelisted file hints
  bool isCompleted;

  ScheduleBlock({
    required this.id,
    required this.title,
    required this.category,
    required this.startTime,
    required this.endTime,
    this.color = 'violet',
    this.blockType = 'normal',
    this.source = 'local',
    this.deviceMode = 'both',
    this.tasks = const [],
    this.blockedApps = const [],
    this.allowedApps = const [],
    this.mobileAllowedApps = const [],
    this.allowedWebsites = const [],
    this.allowedFiles = const [],
    this.isCompleted = false,
  });

  bool get isLaptopStrict => deviceMode == 'laptop_strict';

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category,
        'startTime': startTime,
        'endTime': endTime,
        'color': color,
        'blockType': blockType,
        'source': source,
        'deviceMode': deviceMode,
        'tasks': tasks,
        'blockedApps': blockedApps,
        'allowedApps': allowedApps,
        'mobileAllowedApps': mobileAllowedApps,
        'allowedWebsites': allowedWebsites,
        'allowedFiles': allowedFiles,
        'isCompleted': isCompleted,
      };

  factory ScheduleBlock.fromJson(Map<String, dynamic> j) => ScheduleBlock(
        id: j['id'],
        title: j['title'],
        category: j['category'] ?? 'Deep Work',
        startTime: j['startTime'],
        endTime: j['endTime'],
        color: j['color'] ?? 'violet',
        blockType: j['blockType'] ?? 'normal',
        source: j['source'] ?? 'local',
        deviceMode: j['deviceMode'] ?? 'both',
        tasks: List<String>.from(j['tasks'] ?? []),
        blockedApps: List<String>.from(j['blockedApps'] ?? []),
        allowedApps: List<String>.from(j['allowedApps'] ?? []),
        mobileAllowedApps: List<String>.from(j['mobileAllowedApps'] ?? []),
        allowedWebsites: List<String>.from(j['allowedWebsites'] ?? []),
        allowedFiles: List<String>.from(j['allowedFiles'] ?? []),
        isCompleted: j['isCompleted'] ?? false,
      );
}

class ScheduleProvider extends ChangeNotifier {
  List<ScheduleBlock> _blocks = [];
  Timer? _ticker;
  static const MethodChannel _alarmChannel = MethodChannel('com.sdes.focus/alarm');
  static const MethodChannel _bootChannel = MethodChannel('com.sdes.focus/boot');
  final FlutterLocalNotificationsPlugin _notifs = FlutterLocalNotificationsPlugin();
  bool _notifsReady = false;

  List<ScheduleBlock> get blocks => List.unmodifiable(_blocks);

  /// User's own strict whitelist, used for local blocks with no explicit phone whitelist.
  List<String> defaultAllowed = const [];

  /// Returns the currently active focus block or the next upcoming focus block.
  ScheduleBlock? activeOrNextFocusBlock() {
    final candidates = _blocks.where((b) => !b.isCompleted && b.blockType != 'break').toList();
    if (candidates.isEmpty) return null;
    final now = DateTime.now();
    final fmt = DateFormat('h:mm a');
    for (final b in candidates) {
      try {
        final s = fmt.parse(b.startTime);
        final e = fmt.parse(b.endTime);
        final startDt = DateTime(now.year, now.month, now.day, s.hour, s.minute);
        var endDt = DateTime(now.year, now.month, now.day, e.hour, e.minute);
        if (!endDt.isAfter(startDt)) endDt = endDt.add(const Duration(days: 1));
        if (!now.isBefore(startDt) && now.isBefore(endDt)) return b;
      } catch (_) {}
    }
    return candidates.first;
  }

  /// Duration for starting [b]: remaining minutes if currently inside its window, else full length.
  Duration durationForBlock(ScheduleBlock b) {
    try {
      final fmt = DateFormat('h:mm a');
      final now = DateTime.now();
      final s = fmt.parse(b.startTime);
      final e = fmt.parse(b.endTime);
      final startDt = DateTime(now.year, now.month, now.day, s.hour, s.minute);
      var endDt = DateTime(now.year, now.month, now.day, e.hour, e.minute);
      if (!endDt.isAfter(startDt)) endDt = endDt.add(const Duration(days: 1));
      if (!now.isBefore(startDt) && now.isBefore(endDt)) {
        final rem = endDt.difference(now);
        return rem.inSeconds > 30 ? rem : const Duration(minutes: 1);
      }
      final full = endDt.difference(startDt);
      return full.inMinutes >= 1 ? full : const Duration(minutes: 25);
    } catch (_) {
      return const Duration(minutes: 25);
    }
  }

  /// Phone packages allowed while this block runs (empty => everything non-system is locked).
  List<String> allowedFor(ScheduleBlock b) {
    if (b.isLaptopStrict) return const [];
    if (b.mobileAllowedApps.isNotEmpty) return b.mobileAllowedApps;
    return defaultAllowed;
  }

  Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _notifs.initialize(const InitializationSettings(android: android, iOS: ios));
    _notifsReady = true;
    await _load();
    _startTicker();
    await rearmAllAlarms();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('schedule_blocks') ?? [];
    _blocks = raw.map((s) => ScheduleBlock.fromJson(jsonDecode(s))).toList();
    _blocks.sort((a, b) => _parseMinutes(a.startTime).compareTo(_parseMinutes(b.startTime)));
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'schedule_blocks',
      _blocks.map((b) => jsonEncode(b.toJson())).toList(),
    );
  }

  int _parseMinutes(String t) {
    try {
      final parsed = DateFormat('h:mm a').parse(t);
      return parsed.hour * 60 + parsed.minute;
    } catch (_) {
      return 0;
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) => _checkGracePeriods());
  }

  void _checkGracePeriods() {
    final now = DateTime.now();
    final fmt = DateFormat('h:mm a');
    for (final b in _blocks) {
      if (b.isCompleted) continue;
      try {
        final start = fmt.parse(b.startTime);
        final end = fmt.parse(b.endTime);
        final startDt = DateTime(now.year, now.month, now.day, start.hour, start.minute);
        final endDt = DateTime(now.year, now.month, now.day, end.hour, end.minute);
        final diffToStart = startDt.difference(now).inMinutes;
        final diffToEnd = endDt.difference(now).inMinutes;

        if (diffToStart >= 4 && diffToStart <= 5) {
          _sendNotif(
            'sdes_grace_start_${b.id}',
            'Starting Soon: ${b.title}',
            'Your focus session starts in 5 minutes. Prepare yourself!',
            SDESNotifChannel.schedule,
          );
        }
        if (diffToEnd >= 4 && diffToEnd <= 5) {
          _sendNotif(
            'sdes_grace_end_${b.id}',
            'Last 5 Minutes: ${b.title}',
            'Last 5 minutes! Lock in and finish strong.',
            SDESNotifChannel.schedule,
          );
        }
        if (now.isAfter(endDt) && !b.isCompleted) {
          b.isCompleted = true;
          _save();
          notifyListeners();
        }
      } catch (_) {}
    }
  }

  Future<void> _sendNotif(
    String tag,
    String title,
    String body,
    SDESNotifChannel channel,
  ) async {
    if (!_notifsReady) return;
    const androidDetails = AndroidNotificationDetails(
      'sdes_schedule',
      'SDES Schedule',
      channelDescription: 'Schedule grace period alerts',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    );
    await _notifs.show(
      tag.hashCode.abs() % 10000,
      title,
      body,
      const NotificationDetails(android: androidDetails),
    );
  }

  Future<void> addBlock(ScheduleBlock block) async {
    _blocks.add(block);
    await _scheduleAlarm(block);
    _blocks.sort((a, x) => _parseMinutes(a.startTime).compareTo(_parseMinutes(x.startTime)));
    await _save();
    notifyListeners();
  }

  Future<void> updateBlock(ScheduleBlock block) async {
    final idx = _blocks.indexWhere((x) => x.id == block.id);
    if (idx >= 0) {
      _blocks[idx] = block;
      await _scheduleAlarm(block);
      _blocks.sort((a, x) => _parseMinutes(a.startTime).compareTo(_parseMinutes(x.startTime)));
      await _save();
      notifyListeners();
    }
  }

  /// Merges blocks synced from SDES Desktop while preserving mobile-only local blocks.
  Future<void> mergeDesktopSchedule(
    List<DesktopSyncedBlock> desktopBlocks, {
    List<String> defaultBlockedPackages = const [],
  }) async {
    final localOnly = _blocks.where((b) => b.source != 'desktop').toList();
    final incoming = desktopBlocks.map((db) {
      final isBreak = db.title.toLowerCase().contains('break') ||
          db.title.toLowerCase().contains('lunch');
      return ScheduleBlock(
        id: db.id,
        title: db.title,
        category: isBreak ? 'Break' : (db.deviceMode == 'laptop_strict' ? 'Laptop Focus' : 'Deep Work'),
        startTime: db.startTime12h,
        endTime: db.endTime12h,
        color: isBreak ? 'amber' : (db.deviceMode == 'laptop_strict' ? 'cyan' : 'violet'),
        blockType: isBreak ? 'break' : 'focus',
        source: 'desktop',
        deviceMode: db.deviceMode,
        blockedApps: isBreak ? const [] : defaultBlockedPackages,
        allowedApps: db.allowedApps,
        mobileAllowedApps: db.mobileAllowedApps,
        allowedWebsites: db.allowedWebsites,
        isCompleted: db.isCompleted,
      );
    }).toList();

    // Avoid duplicate re-writes if desktop payload hasn't changed
    final merged = [...localOnly, ...incoming];
    merged.sort((a, b) => _parseMinutes(a.startTime).compareTo(_parseMinutes(b.startTime)));

    final oldSig = _blocks.map((b) => '${b.id}|${b.title}|${b.startTime}|${b.endTime}|${b.isCompleted}|${b.deviceMode}|${b.mobileAllowedApps.join(',')}').join(';');
    final newSig = merged.map((b) => '${b.id}|${b.title}|${b.startTime}|${b.endTime}|${b.isCompleted}|${b.deviceMode}|${b.mobileAllowedApps.join(',')}').join(';');
    if (oldSig == newSig) return;

    _blocks = merged;
    await _save();
    for (final b in incoming) {
      if (!b.isCompleted && b.blockType != 'break') {
        await _scheduleAlarm(b);
      }
    }
    notifyListeners();
  }

  /// Imports blocks generated by the 5-LLM External AI Bridge.
  Future<void> importAiBlocks(
    List<ScheduleBlock> aiBlocks, {
    bool replaceToday = true,
  }) async {
    if (replaceToday) {
      for (final existing in _blocks) {
        await _cancelAlarm(existing.id);
      }
      _blocks.clear();
    }
    for (final b in aiBlocks) {
      _blocks.add(b);
      if (b.blockType != 'break') {
        await _scheduleAlarm(b);
      }
    }
    _blocks.sort((a, x) => _parseMinutes(a.startTime).compareTo(_parseMinutes(x.startTime)));
    await _save();
    notifyListeners();
  }

  Future<void> _scheduleAlarm(ScheduleBlock block) async {
    try {
      final fmt = DateFormat('h:mm a');
      final startTime = fmt.parse(block.startTime);
      final now = DateTime.now();
      var scheduledTime = DateTime(now.year, now.month, now.day, startTime.hour, startTime.minute);
      if (scheduledTime.isBefore(now)) {
        scheduledTime = scheduledTime.add(const Duration(days: 1));
      }
      await _alarmChannel.invokeMethod('scheduleExactAlarm', {
        'timeMs': scheduledTime.millisecondsSinceEpoch,
        'requestId': block.id,
        'title': block.title,
        'apps': block.blockedApps,
        'blockAll': true,
        'allowedApps': allowedFor(block),
      });
    } catch (e) {
      debugPrint('Error scheduling alarm: $e');
    }
  }

  Future<void> rearmAllAlarms() async {
    try {
      await _bootChannel.invokeMethod('rearmAlarms');
    } catch (e) {
      debugPrint('ScheduleProvider: rearmAlarms failed: $e');
    }
  }

  Future<void> stopFocusService() async {
    try {
      await _bootChannel.invokeMethod('stopFocusService');
    } catch (e) {
      debugPrint('ScheduleProvider: stopFocusService failed: $e');
    }
  }

  Future<void> _cancelAlarm(String blockId) async {
    try {
      await _alarmChannel.invokeMethod('cancelAlarm', {'requestId': blockId});
    } catch (e) {
      debugPrint('Error cancelling alarm: $e');
    }
  }

  Future<Map<String, dynamic>?> consumeAutoStart() async {
    try {
      final m = await _alarmChannel.invokeMethod<Map<dynamic, dynamic>>('consumeAutoStart');
      if (m == null || m['blockId'] == null) return null;
      return {
        'blockId': m['blockId']?.toString() ?? '',
        'title': m['title']?.toString() ?? 'Focus session',
        'apps': (m['apps'] as List?)?.map((e) => e.toString()).toList() ?? <String>[],
      };
    } catch (e) {
      debugPrint('Error consuming auto-start: $e');
      return null;
    }
  }

  Future<void> removeBlock(String id) async {
    _blocks.removeWhere((b) => b.id == id);
    await _cancelAlarm(id);
    await _save();
    notifyListeners();
  }

  Future<void> deleteBlock(String id) async => removeBlock(id);

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}

enum SDESNotifChannel { schedule, reminder, alarm }
