import 'schedule_provider.dart';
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

  int _completedSessions = 0;
  final int _blockedAttempts = 0;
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
  ScheduleProvider? _schedule;
  DateTime? _deadline;
  DateTime? _breakEnd;

  VoidCallback? onCompleted;

  void bind(ScheduleProvider schedule) {
    _schedule?.removeListener(_reconcile);
    _schedule = schedule;
    schedule.addListener(_reconcile);
    _reconcile();
  }

  void _reconcile() {
    final schedule = _schedule!;
    final now = DateTime.now();
    final block = schedule.current(now);
    if (block == null) {
      if (_deadline != null) {
        final finished = _state == FocusState.running && !now.isBefore(_deadline!);
        if (finished) {
          _completedSessions++;
          onCompleted?.call();
        }
        _clear(finished ? FocusState.ended : FocusState.idle);
      }
      return;
    }
    if (block.paused && _state == FocusState.break_ && _deadline == block.end) return;
    _deadline = block.end;
    _totalDuration = block.end.difference(block.start);
    _currentTask = block.title;
    _deviceMode = block.deviceMode;
    _isDesktopSynced = block.source == 'desktop';
    _timeSlot = '${block.startTime} – ${block.endTime}';
    _blockedApps = schedule.appsFor(block);
    _state = block.paused ? FocusState.paused : FocusState.running;
    _timer?.cancel();
    _remaining = block.end.difference(now);
    if (!block.paused) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        final left = block.end.difference(DateTime.now());
        if (left <= Duration.zero) {
          _timer?.cancel();
          schedule.refresh();
        } else {
          _remaining = left;
          notifyListeners();
        }
      });
    }
    notifyListeners();
  }

  void pauseFocus() => _schedule?.pauseCurrent();
  void endFocus() => _schedule?.stopCurrent();

  void _clear(FocusState state) {
    _state = state;
    _timer?.cancel();
    _deadline = null;
    _remaining = _totalDuration = Duration.zero;
    _currentTask = _timeSlot = '';
    _blockedApps = [];
    _isDesktopSynced = false;
    _deviceMode = 'both';
    notifyListeners();
  }

  void resetFocus() {
    if (_deadline != null) {
      endFocus();
    } else {
      _clear(FocusState.idle);
    }
  }

  void startBreak({Duration? duration}) {
    pauseFocus();
    if (duration != null) _breakDuration = duration;
    _breakEnd = DateTime.now().add(_breakDuration);
    _state = FocusState.break_;
    _breakRemaining = _breakDuration;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _breakRemaining = _breakEnd!.difference(DateTime.now());
      if (_breakRemaining <= Duration.zero) {
        skipBreak();
      } else {
        notifyListeners();
      }
    });
    notifyListeners();
  }

  void skipBreak() {
    if (_state != FocusState.break_) return;
    _timer?.cancel();
    _state = FocusState.idle;
    if (_deadline != null) _reconcile();
    notifyListeners();
  }

  void extendBreak(Duration extra) {
    if (_state != FocusState.break_) return;
    _breakDuration += extra;
    _breakRemaining += extra;
    _breakEnd = _breakEnd!.add(extra);
    notifyListeners();
  }

  void setEnforcementLevel(EnforcementLevel level) {
    _level = level;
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

  @override
  void dispose() {
    _schedule?.removeListener(_reconcile);
    _timer?.cancel();
    super.dispose();
  }
}
