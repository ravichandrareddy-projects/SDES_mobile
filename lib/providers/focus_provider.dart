import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum FocusState { idle, running, paused, break_, ended }
enum EnforcementLevel { soft, normal, strict, hardcore }

class FocusProvider extends ChangeNotifier {
  FocusState _state = FocusState.idle;
  EnforcementLevel _level = EnforcementLevel.strict;

  Duration _totalDuration = Duration.zero;
  Duration _remaining = Duration.zero;
  Duration _breakDuration = const Duration(minutes: 10);
  Duration _breakRemaining = const Duration(minutes: 10);

  Timer? _timer;
  String _currentTask = '';
  String _timeSlot = '';
  bool _isDesktopSynced = false;
  String _deviceMode = 'both';
  int? _syncedDesktopScheduleId;

  int _completedSessions = 0;
  int _blockedAttempts = 0;
  List<String> _blockedApps = [];

  // Getters
  FocusState get state => _state;
  EnforcementLevel get level => _level;
  Duration get remaining => _remaining;
  Duration get totalDuration => _totalDuration;
  Duration get breakRemaining => _breakRemaining;
  String get currentTask => _currentTask;
  String get timeSlot => _timeSlot;
  bool get isDesktopSynced => _isDesktopSynced;
  String get deviceMode => _deviceMode;
  int get completedSessions => _completedSessions;
  int get blockedAttempts => _blockedAttempts;
  List<String> get blockedApps => _blockedApps;

  double get progressPercent {
    final total = _totalDuration.inSeconds;
    if (total == 0) return 0.0;
    final elapsed = total - _remaining.inSeconds;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  double get breakProgressPercent {
    final total = _breakDuration.inSeconds;
    final rem = _breakRemaining.inSeconds;
    if (total == 0) return 1.0;
    return (1.0 - (rem / total)).clamp(0.0, 1.0);
  }

  String get remainingFormatted {
    final h = _remaining.inHours;
    final m = _remaining.inMinutes.remainder(60);
    final s = _remaining.inSeconds.remainder(60);
    return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get breakRemainingFormatted {
    final m = _breakRemaining.inMinutes;
    final s = _breakRemaining.inSeconds.remainder(60);
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get levelName {
    switch (_level) {
      case EnforcementLevel.soft:
        return 'SOFT';
      case EnforcementLevel.normal:
        return 'NORMAL';
      case EnforcementLevel.strict:
        return 'STRICT';
      case EnforcementLevel.hardcore:
        return 'HARDCORE';
    }
  }

  static const MethodChannel _blockerChannel = MethodChannel('com.sdes.focus/blocker');
  static const MethodChannel _bootChannel = MethodChannel('com.sdes.focus/boot');

  void startFocus() {
    startFocusWith();
  }

  void startFocusWith({
    List<String>? extraApps,
    bool blockAll = false,
    List<String> allowedApps = const [],
  }) {
    final merged = <String>{..._blockedApps};
    if (extraApps != null) {
      for (final p in extraApps) {
        final pkg = p.trim();
        if (pkg.isNotEmpty) merged.add(pkg);
      }
    }
    _blockedApps = merged.toList();
    if (_remaining.inSeconds <= 0) {
      return;
    }
    _state = FocusState.running;
    _timer?.cancel();
    _invokeBlocker('startBlocking', {
      'apps': _blockedApps,
      'title': _currentTask.isEmpty ? 'Deep Focus' : _currentTask,
      'blockAll': blockAll,
      'allowedApps': allowedApps,
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_remaining.inSeconds > 0) {
        _remaining -= const Duration(seconds: 1);
        notifyListeners();
      } else {
        endFocus();
      }
    });
    notifyListeners();
  }

  /// Mirrors an active Desktop focus session automatically on Android.
  void syncFromDesktopSession({
    required bool isActive,
    int? scheduleId,
    String? taskName,
    int? endTimeMs,
    String deviceMode = 'both',
    List<String> blockPackages = const [],
    List<String> allowedApps = const [],
  }) {
    if (isActive) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final remainingSecs = endTimeMs != null
          ? ((endTimeMs - nowMs) ~/ 1000).clamp(60, 12 * 3600)
          : 45 * 60;

      final sameDesktopSession =
          _isDesktopSynced && _state == FocusState.running && _syncedDesktopScheduleId == scheduleId;

      _isDesktopSynced = true;
      _deviceMode = deviceMode;
      _syncedDesktopScheduleId = scheduleId;
      _currentTask = (taskName != null && taskName.trim().isNotEmpty)
          ? taskName.trim()
          : 'Desktop Focus Session';
      _timeSlot = deviceMode == 'laptop_strict'
          ? 'Laptop Focus • Phone Locked'
          : 'Synced with SDES Desktop';

      if (!sameDesktopSession) {
        _totalDuration = Duration(seconds: remainingSecs);
        _remaining = Duration(seconds: remainingSecs);
        startFocusWith(
          extraApps: blockPackages,
          blockAll: true,
          allowedApps: deviceMode == 'laptop_strict' ? const [] : allowedApps,
        );
      } else {
        // Gently resync drift > 15s
        if ((_remaining.inSeconds - remainingSecs).abs() > 15) {
          _remaining = Duration(seconds: remainingSecs);
        }
        notifyListeners();
      }
    } else if (_isDesktopSynced) {
      // Desktop ended the synced focus session -> release Android lock cleanly
      _isDesktopSynced = false;
      _syncedDesktopScheduleId = null;
      _deviceMode = 'both';
      if (_state == FocusState.running) {
        resetFocus();
      } else {
        notifyListeners();
      }
    }
  }

  void pauseFocus() {
    _state = FocusState.paused;
    _timer?.cancel();
    notifyListeners();
  }

  void endFocus() {
    _state = FocusState.ended;
    _isDesktopSynced = false;
    _syncedDesktopScheduleId = null;
    _timer?.cancel();
    _invokeBlocker('stopBlocking');
    _invokeBoot('stopFocusService');
    _completedSessions++;
    notifyListeners();
  }

  void startBreak({Duration? duration}) {
    if (duration != null) _breakDuration = duration;
    _state = FocusState.break_;
    _breakRemaining = _breakDuration;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_breakRemaining.inSeconds > 0) {
        _breakRemaining -= const Duration(seconds: 1);
        notifyListeners();
      } else {
        _state = FocusState.idle;
        _timer?.cancel();
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void extendBreak(Duration extra) {
    _breakDuration += extra;
    _breakRemaining += extra;
    notifyListeners();
  }

  void resetFocus() {
    _state = FocusState.idle;
    _isDesktopSynced = false;
    _syncedDesktopScheduleId = null;
    _remaining = _totalDuration;
    _timer?.cancel();
    _invokeBlocker('stopBlocking');
    _invokeBoot('stopFocusService');
    notifyListeners();
  }

  void setEnforcementLevel(EnforcementLevel level) {
    _level = level;
    notifyListeners();
  }

  void setQuickSession({String? task, Duration? duration}) {
    if (task != null) _currentTask = task.trim();
    if (duration != null && _state != FocusState.running) {
      _totalDuration = duration;
      _remaining = duration;
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>> getShieldDiagnostics() async {
    try {
      final res = await _blockerChannel.invokeMapMethod<String, dynamic>('getShieldDiagnostics');
      return res ?? const {};
    } catch (_) {
      return const {};
    }
  }

  void setTask(String task, String slot, Duration duration, {String deviceMode = 'both'}) {
    _currentTask = task;
    _timeSlot = slot;
    _deviceMode = deviceMode;
    _totalDuration = duration;
    _remaining = duration;
    _state = FocusState.idle;
    _timer?.cancel();
    notifyListeners();
  }

  void setBlockedApps(List<String> apps) {
    _blockedApps = apps;
    notifyListeners();
  }

  void recordBlockedAttempt() {
    _blockedAttempts++;
    notifyListeners();
  }

  void _invokeBlocker(String method, [Map<String, dynamic>? args]) {
    try {
      _blockerChannel.invokeMethod(method, args);
    } catch (_) {}
  }

  void _invokeBoot(String method) {
    try {
      _bootChannel.invokeMethod(method);
    } catch (_) {}
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
