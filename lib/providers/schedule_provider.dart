import 'ego_inventory.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart' show DateUtils;
import 'settings_provider.dart';
import '../services/desktop_sync_service.dart';

class SessionReport {
  final String key;
  final String title;
  final int end;
  final int planned;
  final int focused;
  final bool stopped;
  final int? attempts;
  const SessionReport(this.key, this.title, this.end, this.planned, this.focused, this.stopped,
      [this.attempts]);

  int get score => planned <= 0 ? 0 : (100 * focused ~/ planned).clamp(0, 100);
  String get status => stopped ? 'Timer stopped' : 'Session complete';

  Map<String, dynamic> toJson() => {
        'key': key,
        'title': title,
        'end': end,
        'planned': planned,
        'focused': focused,
        'stopped': stopped,
        'attempts': attempts,
        'score': score,
      };

  factory SessionReport.fromJson(Map<String, dynamic> json) => SessionReport(json['key'], json['title'],
      json['end'], json['planned'], json['focused'], json['stopped'], json['attempts']);
}

enum DayGrade { rest, empty, yellow, green, fire }

class FocusDay {
  DayGrade get grade {
    if (planned == 0) return DayGrade.rest;
    if (focused == 0) return DayGrade.empty;
    if (focused * 100 >= planned * 94) return DayGrade.fire;
    return focused * 2 >= planned ? DayGrade.green : DayGrade.yellow;
  }

  int get coins => switch (grade) {
        DayGrade.fire => 3,
        DayGrade.green => 2,
        _ => 0,
      };

  FocusDay withPending(int ms) =>
      FocusDay(planned: planned + ms, focused: focused, completed: completed, sessions: sessions + 1);

  const FocusDay({this.planned = 0, this.focused = 0, this.completed = 0, this.sessions = 0});
  final int planned;
  final int focused;
  final int completed;
  final int sessions;
  int? get score => planned == 0 ? null : (100 * focused ~/ planned).clamp(0, 100);

  FocusDay add(SessionReport report) => FocusDay(
        planned: planned + report.planned,
        focused: focused + report.focused,
        completed: completed + (!report.stopped && report.focused > 0 ? 1 : 0),
        sessions: sessions + 1,
      );
  Map<String, int> toJson() =>
      {'planned': planned, 'focused': focused, 'completed': completed, 'sessions': sessions};
  factory FocusDay.fromJson(Map<String, dynamic> data) => FocusDay(
      planned: data['planned'],
      focused: data['focused'],
      completed: data['completed'],
      sessions: data['sessions']);
}

// Use local calendar dates, not elapsed 24-hour periods across DST boundaries.
class FocusHistory {
  final Map<String, FocusDay> _days = {};
  static String _key(DateTime day) => DateUtils.dateOnly(day).toIso8601String().split('T').first;
  FocusDay on(DateTime day) => _days[_key(day)] ?? const FocusDay();

  void record(SessionReport report) {
    final date = DateTime.fromMillisecondsSinceEpoch(report.end);
    _days[_key(date)] = on(date).add(report);
  }

  // One credit per closed local date. Reopening the app never posts a second
  // credit. No timer or background task needs to run at midnight.
  Map<String, int> earnings(DateTime now) {
    final today = _key(now);
    return {
      for (final entry in _days.entries)
        if (entry.key.compareTo(today) < 0 && entry.value.coins > 0) entry.key: entry.value.coins
    };
  }

  // Only scheduled days participate. Today can still be in progress.
  int streak(DateTime now, {bool pendingToday = false}) {
    final today = _key(now);
    final dates = _days.keys.where((d) => d.compareTo(today) <= 0).toList()..sort();
    var count = 0;
    for (final date in dates.reversed) {
      final grade = _days[date]!.grade;
      if (grade == DayGrade.rest) continue;
      if (date == today && (pendingToday || grade != DayGrade.fire)) continue;
      if (grade != DayGrade.fire) break;
      count++;
    }
    return count;
  }

  void restore(String raw) {
    final data = jsonDecode(raw) as Map<String, dynamic>;
    for (final item in data.entries) {
      _days[item.key] = FocusDay.fromJson(item.value);
    }
  }

  String encode() => jsonEncode(_days);
}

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

  int? trackedFrom;
  int? pausedAt;
  int pausedMs = 0;
  String get sessionKey => '${id}_${start.millisecondsSinceEpoch}';

  void copyProgress(ScheduleBlock other) {
    paused = other.paused;
    pausedAt = other.pausedAt;
    pausedMs = other.pausedMs;
    trackedFrom = other.trackedFrom;
  }

  void pause(DateTime at) {
    pausedAt ??= at.millisecondsSinceEpoch;
    paused = true;
  }

  SessionReport result({DateTime? stop}) {
    final from = trackedFrom ?? start.millisecondsSinceEpoch;
    final until = (stop ?? end).millisecondsSinceEpoch;
    final planned = end.millisecondsSinceEpoch - from;
    final worked = (pausedAt ?? until) - from - pausedMs;
    return SessionReport(sessionKey, title, until, planned, worked.clamp(0, planned), stop != null);
  }

  bool paused;
  bool customApps;
  String? iosSelection;
  DateTime start = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime end = DateTime.fromMillisecondsSinceEpoch(0);

  bool get isBreak => blockType == 'break' || category.toLowerCase() == 'break';

  bool contains(DateTime now) => !isCompleted && !now.isBefore(start) && now.isBefore(end);

  String get dayLabel {
    final now = DateTime.now();
    if (DateUtils.isSameDay(start, now)) return 'Today';
    if (DateUtils.isSameDay(start, DateTime(now.year, now.month, now.day + 1))) return 'Tomorrow';
    return DateFormat('MMM d').format(start);
  }

  void resolve(DateTime now, {bool rollForward = false}) {
    if (end.millisecondsSinceEpoch != 0) return;
    final fmt = DateFormat('h:mm a', 'en_US');
    final s = fmt.parse(startTime);
    final e = fmt.parse(endTime);
    DateTime on(DateTime t, int offset) => DateTime(now.year, now.month, now.day + offset, t.hour, t.minute);
    start = on(s, 0);
    end = on(e, 0);
    if (end == start) throw const FormatException('Empty focus window');
    final overnight = end.isBefore(start);
    if (overnight) end = on(e, 1);
    if (rollForward && !end.isAfter(now)) {
      start = on(s, 1);
      end = on(e, 1);
    }
  }

  void begin(DateTime clock) {
    if (!contains(clock)) {
      final duration = end.difference(start);
      trackedFrom = null;
      pausedAt = null;
      pausedMs = 0;
      start = clock;
      end = clock.add(duration);
      final fmt = DateFormat('h:mm a', 'en_US');
      startTime = fmt.format(start);
      endTime = fmt.format(end);
    }
    if (pausedAt != null) pausedMs += clock.millisecondsSinceEpoch - pausedAt!;
    pausedAt = null;
    paused = false;
    isCompleted = false;
  }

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
    this.paused = false,
    this.customApps = false,
    this.iosSelection,
  });

  Map<String, dynamic> desktopPayload() => {
        'taskName': title,
        'startTime': DateFormat('HH:mm').format(start),
        'endTime': DateFormat('HH:mm').format(end),
        'deviceMode': deviceMode,
        'allowedApps': allowedApps,
        'allowedWebsites': allowedWebsites,
        'allowedFiles': allowedFiles,
        'mobileAllowedApps': mobileAllowedApps,
      };
  String get matchingKey => jsonEncode([
        title.trim().toLowerCase(),
        DateFormat('yyyy-MM-dd HH:mm').format(start),
        DateFormat('yyyy-MM-dd HH:mm').format(end)
      ]);
  bool get isLaptopStrict => deviceMode == 'laptop_strict';

  Map<String, dynamic> toJson() => {
        'id': id,
        'startMs': start.millisecondsSinceEpoch,
        'endMs': end.millisecondsSinceEpoch,
        'paused': paused,
        'trackedFrom': trackedFrom,
        'pausedAt': pausedAt,
        'pausedMs': pausedMs,
        'customApps': customApps,
        'iosSelection': iosSelection,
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
        paused: j['paused'] ?? false,
        iosSelection: j['iosSelection'],
        customApps:
            j['customApps'] ?? (j['source'] == 'local' && (j['blockedApps'] as List? ?? []).isNotEmpty),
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
      )
        ..trackedFrom = j['trackedFrom']
        ..pausedAt = j['pausedAt']
        ..pausedMs = j['pausedMs'] ?? 0
        ..start = DateTime.fromMillisecondsSinceEpoch(j['startMs'] ?? 0)
        ..end = DateTime.fromMillisecondsSinceEpoch(j['endMs'] ?? 0);
}

class ScheduleProvider extends ChangeNotifier {
  static const _channel = MethodChannel('com.sdes.focus/blocker');
  final List<ScheduleBlock> _blocks = [];
  bool _social = false;
  bool _mobileOnly = false;
  bool _visible(ScheduleBlock b) => _social ? b.source == 'social' : b.source != 'social' || !b.isCompleted;
  List<ScheduleBlock> get blocks => List.unmodifiable(_blocks.where(_visible));

  ScheduleBlock? socialConflict(int minutes) {
    final now = DateTime.now();
    final end = now.add(Duration(minutes: minutes));
    return blocks
        .where((b) => !b.isCompleted && !b.isBreak && b.start.isBefore(end) && b.end.isAfter(now))
        .firstOrNull;
  }

  Future<void> stopSocialPause() {
    final now = DateTime.now();
    for (final b in _blocks.where((b) => b.source == 'social' && b.contains(now))) {
      _record(b.result(stop: now));
      b.isCompleted = true;
    }
    return _changed();
  }

  Future<void> startSocialPause(int minutes) {
    final start = DateTime.now();
    final end = start.add(Duration(minutes: minutes));
    final clock = DateFormat('h:mm a', 'en_US');
    final rules = _settings!;
    if (minutes <= 0 ||
        socialConflict(minutes) != null ||
        (rules.socialApps.isEmpty && rules.socialSelection == null)) return Future.value();
    final b = ScheduleBlock(
        id: 'social_${start.millisecondsSinceEpoch}',
        title: 'Social pause',
        category: 'Social',
        source: 'social',
        startTime: clock.format(start),
        endTime: clock.format(end),
        customApps: true,
        blockedApps: rules.socialApps,
        iosSelection: rules.socialSelection)
      ..start = start
      ..end = end;
    return addBlock(b);
  }

  Future<void> clearDesktop() {
    _onLaptop.clear();
    _blocks.removeWhere((b) => b.source == 'desktop');
    return _changed();
  }

  SettingsProvider? _settings;
  Timer? _boundary;
  String? _published;
  String? warning;
  int _revision = 0;
  bool _disposed = false;

  void Function(SessionReport)? onReport;
  final List<SessionReport> _reports = [];
  List<SessionReport> get reports => List.unmodifiable(_reports);

  final history = FocusHistory();
  final inventory = EgoInventory();
  int get coins =>
      history.earnings(DateTime.now()).values.fold<int>(0, (sum, n) => sum + n) - inventory.spent;
  Future<bool> equip(EgoItem item, bool enable) async {
    final success = await inventory.change(item, available: coins, enable: enable);
    if (success && !_disposed) notifyListeners();
    return success;
  }

  // Reports are credited on the end date, including overnight sessions.
  FocusDay progressOn(DateTime date) {
    var day = history.on(date);
    for (final block in _blocks) {
      if (block.isBreak || block.isCompleted || !DateUtils.isSameDay(block.end, date)) continue;
      day = day.withPending(block.result().planned);
    }
    return day;
  }

  void _record(SessionReport report, {bool restoring = false}) {
    if (_reports.any((r) => r.key == report.key)) return;
    _reports.add(report);
    if (!restoring) history.record(report);
    if (!restoring && DateTime.now().millisecondsSinceEpoch - report.end < 5000) onReport?.call(report);
    _reports.sort((a, b) => b.end.compareTo(a.end));
    if (_reports.length > 30) _reports.removeLast();
  }

  Future<void> _storeReports(SharedPreferences prefs) async {
    final pending = _reports.where((r) => r.attempts == null).toList();
    if (pending.isNotEmpty && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final counts = await _channel.invokeMapMethod<String, int>(
            'sessionAttempts', pending.map((r) => r.key).toList());
        if (counts != null && !_disposed) {
          for (final r in pending) {
            final index = _reports.indexOf(r);
            if (index >= 0)
              _reports[index] =
                  SessionReport(r.key, r.title, r.end, r.planned, r.focused, r.stopped, counts[r.key] ?? 0);
          }
          notifyListeners();
        }
      } on PlatformException catch (error) {
        debugPrint('Could not load blocked attempts: $error');
      } on MissingPluginException {
        // Timed reports remain available without Android usage data.
      }
    }
    await prefs.setString('focus_days', history.encode());
    await prefs.setStringList('focus_reports', _reports.map((r) => jsonEncode(r.toJson())).toList());
  }

  Future<void> init({SettingsProvider? settings}) async {
    _settings = settings;
    _social = settings?.socialOnly ?? false;
    _mobileOnly = settings?.isMobileOnly ?? false;
    final prefs = await SharedPreferences.getInstance();
    await inventory.restore(prefs);
    final savedDays = prefs.getString('focus_days');
    if (savedDays != null) history.restore(savedDays);
    for (final raw in prefs.getStringList('focus_reports') ?? <String>[]) {
      final report = SessionReport.fromJson(jsonDecode(raw));
      if (savedDays == null) history.record(report);
      _record(report, restoring: true);
    }
    for (final raw in prefs.getStringList('schedule_blocks') ?? <String>[]) {
      try {
        final b = ScheduleBlock.fromJson(jsonDecode(raw));
        b.resolve(DateTime.now());
        _blocks.add(b);
      } on FormatException catch (error) {
        debugPrint('Invalid schedule: $error');
      }
    }
    if (_mobileOnly) _blocks.removeWhere((b) => b.source == 'desktop');
    settings?.addListener(_rulesChanged);
    await _changed();
  }

  void _rulesChanged() {
    final social = _settings!.socialOnly;
    final mobile = _settings!.isMobileOnly;
    if (_social != social || _mobileOnly != mobile) {
      _social = social;
      _mobileOnly = mobile;
      if (mobile) _blocks.removeWhere((b) => b.source == 'desktop');
      unawaited(_changed());
      return;
    }
    unawaited(_publish());
    notifyListeners();
  }

  // The schedule is a collection of one-shot intervals, earliest first.
  // For overlaps, the most recently started session owns the timer.
  ScheduleBlock? current(DateTime now) =>
      _blocks.reversed.where((b) => _visible(b) && b.contains(now) && !b.isBreak).firstOrNull;

  ScheduleBlock? activeOrNextFocusBlock() {
    final now = DateTime.now();
    return current(now) ??
        _blocks.where((b) => _visible(b) && !b.isCompleted && !b.isBreak && b.start.isAfter(now)).firstOrNull;
  }

  Duration durationForBlock(ScheduleBlock b) {
    final now = DateTime.now();
    if (b.isCompleted || !b.end.isAfter(now)) return Duration.zero;
    return b.end.difference(now.isBefore(b.start) ? b.start : now);
  }

  bool blocksAll(ScheduleBlock b) =>
      b.isLaptopStrict ||
      (!b.customApps && (b.mobileAllowedApps.isNotEmpty || (_settings?.blockAllDuringFocus ?? false)));

  List<String> appsFor(ScheduleBlock b) =>
      b.customApps && !b.isLaptopStrict ? b.blockedApps : _settings?.activeBlockedPackages ?? const [];

  List<String> allowedFor(ScheduleBlock b) {
    if (b.isLaptopStrict) return const [];
    if (b.mobileAllowedApps.isNotEmpty) return b.mobileAllowedApps;
    return _settings?.allowedDuringFocusPackages ?? const [];
  }

  Map<String, dynamic> plan(DateTime now) => {
        'always': _settings?.alwaysBlockedPackages ?? const <String>[],
        'reports': [
          if (_reports.isNotEmpty) _reports.first.toJson(),
          for (final b in _blocks.where(_visible))
            if (!b.isCompleted && !b.isBreak && b.end.isAfter(now)) b.result().toJson(),
        ],
        'windows': [
          for (final b in _blocks.where(_visible))
            if (!b.isCompleted && !b.isBreak && !b.paused && b.end.isAfter(now))
              {
                'id': b.id,
                'title': b.title,
                'start': b.start.millisecondsSinceEpoch,
                'end': b.end.millisecondsSinceEpoch,
                'blockAll': blocksAll(b),
                'allowed': blocksAll(b) ? allowedFor(b) : const <String>[],
                'apps': blocksAll(b) ? const <String>[] : appsFor(b),
                'selection': b.iosSelection,
              }
        ],
      };

  Future<void> _publish() async {
    final raw = jsonEncode(plan(DateTime.now()));
    if (_published == raw) return;
    _published = raw;
    final revision = ++_revision;
    String? message;
    try {
      message = await _channel.invokeMethod<String>('replacePlan', raw);
    } on PlatformException catch (error) {
      message = error.message ?? 'Check your focus permissions and try again.';
    } on MissingPluginException {
      message = 'App blocking is unavailable on this device.';
    }
    if (revision != _revision || _disposed) return;
    if (message != null) _published = null;
    if (message != warning) {
      warning = message;
      notifyListeners();
    }
  }

  Future<void> refresh() {
    _published = null;
    return _changed();
  }

  Future<void> _changed() async {
    _boundary?.cancel();
    final now = DateTime.now();
    _blocks.sort((a, b) {
      final order = a.start.compareTo(b.start);
      return order == 0 ? a.id.compareTo(b.id) : order;
    });
    DateTime? next;
    for (final b in _blocks) {
      if (!_visible(b)) {
        // Remember the plan without running its timers or scoring missed time.
        if (!b.isCompleted) b.trackedFrom = null;
        continue;
      }
      if (!b.isCompleted && !b.end.isAfter(now)) {
        if (!b.isBreak && b.trackedFrom != null) _record(b.result());
        b.isCompleted = true;
      } else if (!b.isCompleted) {
        b.trackedFrom ??= (now.isBefore(b.start) ? b.start : now).millisecondsSinceEpoch;
      }
      if (b.isCompleted) continue;
      final at = b.start.isAfter(now) ? b.start : b.end;
      if (next == null || at.isBefore(next)) next = at;
    }
    if (next != null) _boundary = Timer(next.difference(now), refresh);
    final native = _publish();
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('schedule_blocks', _blocks.map((b) => jsonEncode(b.toJson())).toList());
    await native;
    await _storeReports(prefs);
  }

  Future<void> addBlock(ScheduleBlock block, {bool now = false}) {
    final clock = DateTime.now();
    block.resolve(clock, rollForward: true);
    if (now && !block.isBreak) block.begin(clock);
    _blocks.removeWhere((b) => b.id == block.id);
    _blocks.add(block);
    return _changed();
  }

  Future<void> updateBlock(ScheduleBlock block) => addBlock(block);

  Future<void> startNow(ScheduleBlock b) {
    b.begin(DateTime.now());
    return _changed();
  }

  Future<void> pauseCurrent() {
    final now = DateTime.now();
    for (final b in _blocks.where((b) => _visible(b) && b.contains(now) && !b.isBreak)) {
      b.pause(now);
    }
    return _changed();
  }

  Future<void> stopCurrent() {
    final now = DateTime.now();
    for (final b in _blocks.where((b) => _visible(b) && b.contains(now) && !b.isBreak)) {
      _record(b.result(stop: now));
      b.isCompleted = true;
      b.paused = false;
    }
    return _changed();
  }

  final _onLaptop = <String>{};
  List<ScheduleBlock> pendingForLaptop(DateTime now) {
    if (_mobileOnly || _social) return [];
    final seen = {..._onLaptop};
    return _blocks
        .where((b) =>
            b.source != 'desktop' &&
            !b.isBreak &&
            !b.isCompleted &&
            b.start.isAfter(now) &&
            DateUtils.isSameDay(b.start, now) &&
            DateUtils.isSameDay(b.end, now) &&
            seen.add(b.matchingKey))
        .toList();
  }

  Future<void> syncDesktop(DesktopSyncSnapshot snap) async {
    if (_mobileOnly || _social) return;
    final now = DateTime.now();
    final previous = {for (final b in _blocks.where((b) => b.source == 'desktop')) b.id: b};
    final incoming = <ScheduleBlock>[];
    for (final db in snap.todaySchedule) {
      final isBreak = RegExp('break|lunch', caseSensitive: false).hasMatch(db.title);
      final b = ScheduleBlock(
        id: db.id,
        title: db.title,
        category: isBreak ? 'Break' : 'Deep Work',
        startTime: db.startTime12h,
        endTime: db.endTime12h,
        blockType: isBreak ? 'break' : 'focus',
        source: 'desktop',
        deviceMode: db.deviceMode,
        allowedApps: db.allowedApps,
        mobileAllowedApps: db.mobileAllowedApps,
        allowedWebsites: db.allowedWebsites,
        isCompleted: db.isCompleted,
      )..resolve(now);
      final old = previous[b.id];
      if (old != null && old.start == b.start && old.end == b.end) {
        b.isCompleted = b.isCompleted || old.isCompleted;
        b.copyProgress(old);
      }
      incoming.add(b);
    }
    // One desktop task can be present in both the calendar and live fields.
    final scheduled = incoming.where((b) => b.id == 'desktop_${snap.scheduleId}').firstOrNull;
    if (snap.isActive && scheduled != null) {
      final liveEnd = snap.endTimeMs;
      if (liveEnd != null && liveEnd > now.millisecondsSinceEpoch) {
        scheduled.end = DateTime.fromMillisecondsSinceEpoch(liveEnd);
      }
      if (scheduled.start.isAfter(now))
        scheduled.start =
            previous[scheduled.id]?.start.isBefore(now) == true ? previous[scheduled.id]!.start : now;
      scheduled.deviceMode = snap.deviceMode;
      scheduled.mobileAllowedApps = snap.mobileAllowedApps;
      final prior = previous[scheduled.id];
      if (prior != null && prior.start == scheduled.start) {
        scheduled.copyProgress(prior);
        scheduled.isCompleted = scheduled.isCompleted || prior.isCompleted;
      }
    } else if (snap.isActive) {
      final id = 'live_${snap.scheduleId}_${snap.startedAt ?? snap.endTimeMs ?? snap.taskName}';
      final old = previous[id];
      final end = snap.endTimeMs != null
          ? DateTime.fromMillisecondsSinceEpoch(snap.endTimeMs!)
          : old?.end ?? now.add(const Duration(minutes: 45));
      final start = old?.start ?? now;
      final fmt = DateFormat('h:mm a');
      incoming.add(ScheduleBlock(
        id: id,
        title: snap.taskName ?? 'Desktop focus',
        category: 'Deep Work',
        source: 'desktop',
        startTime: fmt.format(start),
        endTime: fmt.format(end),
        deviceMode: snap.deviceMode,
        mobileAllowedApps: snap.mobileAllowedApps,
        isCompleted: old?.isCompleted ?? false,
        paused: old?.paused ?? false,
      )
        ..start = start
        ..end = end);
      if (old != null) incoming.last.copyProgress(old);
    }
    _onLaptop
      ..clear()
      ..addAll(incoming.map((b) => b.matchingKey));
    // The desktop echoes phone imports under new numeric IDs. Keep local IDs
    // and custom app selections so a round trip never creates a second alarm.
    final authored =
        _blocks.where((b) => b.source == 'ai' || b.source == 'local').map((b) => b.matchingKey).toSet();
    incoming.removeWhere((b) => authored.contains(b.matchingKey));
    for (final b in incoming) {
      if (b.end.isAfter(now))
        b.trackedFrom ??= (now.isBefore(b.start) ? b.start : now).millisecondsSinceEpoch;
      if (!b.end.isAfter(now)) b.isCompleted = true;
    }
    if (incoming.length == previous.length &&
        incoming.every((b) => jsonEncode(b.toJson()) == jsonEncode(previous[b.id]?.toJson()))) return;
    _blocks.removeWhere((b) => b.source == 'desktop');
    _blocks.addAll(incoming);
    await _changed();
  }

  Future<void> importAiBlocks(List<ScheduleBlock> aiBlocks, {bool replaceToday = true}) {
    if (replaceToday)
      _blocks.removeWhere((b) => !b.isCompleted && DateUtils.isSameDay(b.start, DateTime.now()));
    for (final b in aiBlocks) {
      b.resolve(DateTime.now());
      _blocks.add(b);
    }
    return _changed();
  }

  Future<void> removeBlock(String id) {
    _blocks.removeWhere((b) => b.id == id);
    return _changed();
  }

  Future<void> deleteBlock(String id) => removeBlock(id);

  @override
  void dispose() {
    _disposed = true;
    _settings?.removeListener(_rulesChanged);
    _boundary?.cancel();
    super.dispose();
  }
}
