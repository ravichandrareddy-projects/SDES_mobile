import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum FocusState { idle, running, paused, break_, ended }
enum EnforcementLevel { soft, normal, strict, hardcore }

class FocusProvider extends ChangeNotifier {
  FocusState _state = FocusState.idle;
  EnforcementLevel _level = EnforcementLevel.strict;

  Duration _totalDuration = const Duration(minutes: 25);
  Duration _remaining = const Duration(minutes: 25);
  Duration _breakDuration = const Duration(minutes: 10);
  Duration _breakRemaining = const Duration(minutes: 10);

  Timer? _timer;
  String _currentTask = '';
  String _timeSlot = '';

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
    return 1.0 - (rem / total);
  }

  String get remainingFormatted {
    final h = _remaining.inHours;
    final m = _remaining.inMinutes.remainder(60);
    final s = _remaining.inSeconds.remainder(60);
    // Always show consistent width: MM:SS or H:MM:SS
    if (h > 0) {
      return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
    }
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get breakRemainingFormatted {
    final m = _breakRemaining.inMinutes;
    final s = _breakRemaining.inSeconds.remainder(60);
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  String get levelName {
    switch (_level) {
      case EnforcementLevel.soft: return 'SOFT';
      case EnforcementLevel.normal: return 'NORMAL';
      case EnforcementLevel.strict: return 'STRICT';
      case EnforcementLevel.hardcore: return 'HARDCORE';
    }
  }

  static const MethodChannel _blockerChannel = MethodChannel('com.sdes.focus/blocker');
  static const MethodChannel _bootChannel    = MethodChannel('com.sdes.focus/boot');

  void startFocus() {
    startFocusWith();
  }

  /// Starts focus, merging per-session apps with globally blocked-during-focus
  /// apps so "I blocked Instagram in App Restrictions" actually takes effect
  /// even when the schedule block's own list is empty.
  void startFocusWith({List<String>? extraApps}) {
    final merged = <String>{..._blockedApps};
    if (extraApps != null) {
      for (final p in extraApps) {
        final pkg = p.trim();
        if (pkg.isNotEmpty) merged.add(pkg);
      }
    }
    _blockedApps = merged.toList();
    if (_remaining.inSeconds <= 0) {
      _remaining = _totalDuration.inSeconds > 0 ? _totalDuration : const Duration(minutes: 25);
    }
    _state = FocusState.running;
    _timer?.cancel();
    _blockerChannel.invokeMethod('startBlocking', {'apps': _blockedApps});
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

  void pauseFocus() {
    _state = FocusState.paused;
    _timer?.cancel();
    notifyListeners();
  }

  void endFocus() {
    _state = FocusState.ended;
    _timer?.cancel();
    _blockerChannel.invokeMethod('stopBlocking');
    _bootChannel.invokeMethod('stopFocusService'); // dismiss persistent notification
    _completedSessions++;
    notifyListeners();
  }

  void startBreak() {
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

  void resetFocus() {
    _state = FocusState.idle;
    _remaining = _totalDuration;
    _timer?.cancel();
    _blockerChannel.invokeMethod('stopBlocking');
    _bootChannel.invokeMethod('stopFocusService'); // dismiss persistent notification
    notifyListeners();
  }

  void setEnforcementLevel(EnforcementLevel level) {
    _level = level;
    notifyListeners();
  }

  void setTask(String task, String slot, Duration duration) {
    _currentTask = task;
    _timeSlot = slot;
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

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
