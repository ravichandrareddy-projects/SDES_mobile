import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';

class AlarmModel {
  final String id;
  String label;
  int hour;
  int minute;
  List<bool> repeatDays; // Mon-Sun
  bool isEnabled;
  bool useVoice;
  String userName;

  AlarmModel({
    required this.id,
    required this.label,
    required this.hour,
    required this.minute,
    List<bool>? repeatDays,
    this.isEnabled = true,
    this.useVoice = true,
    this.userName = 'Warrior',
  }) : repeatDays = repeatDays ?? List.filled(7, false);

  String get timeString {
    final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'hour': hour,
        'minute': minute,
        'repeatDays': repeatDays,
        'isEnabled': isEnabled,
        'useVoice': useVoice,
        'userName': userName,
      };

  factory AlarmModel.fromJson(Map<String, dynamic> j) => AlarmModel(
        id: j['id'],
        label: j['label'],
        hour: j['hour'],
        minute: j['minute'],
        repeatDays: List<bool>.from(j['repeatDays']),
        isEnabled: j['isEnabled'],
        useVoice: j['useVoice'],
        userName: j['userName'] ?? 'Warrior',
      );
}

class AlarmProvider extends ChangeNotifier {
  List<AlarmModel> _alarms = [];
  final FlutterLocalNotificationsPlugin _notifs = FlutterLocalNotificationsPlugin();
  final FlutterTts _tts = FlutterTts();
  bool _initialized = false;

  List<AlarmModel> get alarms => _alarms;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('ic_focus');
    const ios = DarwinInitializationSettings();
    await _notifs.initialize(
      const InitializationSettings(android: android, iOS: ios),
    );
    await _tts.setLanguage('en-US');
    await _tts.setSpeechRate(0.45);
    await _tts.setVolume(1.0);
    await _tts.setPitch(1.0);
    await _load();
    _initialized = true;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('alarms') ?? [];
    _alarms = raw.map((s) => AlarmModel.fromJson(jsonDecode(s))).toList();
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('alarms', _alarms.map((a) => jsonEncode(a.toJson())).toList());
  }

  Future<void> addAlarm(AlarmModel alarm) async {
    _alarms.add(alarm);
    await _scheduleAlarmNotif(alarm);
    await _save();
    notifyListeners();
  }

  Future<void> updateAlarm(AlarmModel alarm) async {
    final idx = _alarms.indexWhere((a) => a.id == alarm.id);
    if (idx >= 0) {
      await _cancelAlarmNotif(_alarms[idx]);
      _alarms[idx] = alarm;
      if (alarm.isEnabled) await _scheduleAlarmNotif(alarm);
      await _save();
      notifyListeners();
    }
  }

  Future<void> toggleAlarm(String id) async {
    final idx = _alarms.indexWhere((a) => a.id == id);
    if (idx >= 0) {
      _alarms[idx].isEnabled = !_alarms[idx].isEnabled;
      if (_alarms[idx].isEnabled) {
        await _scheduleAlarmNotif(_alarms[idx]);
      } else {
        await _cancelAlarmNotif(_alarms[idx]);
      }
      await _save();
      notifyListeners();
    }
  }

  Future<void> deleteAlarm(String id) async {
    final alarm = _alarms.firstWhere((a) => a.id == id);
    await _cancelAlarmNotif(alarm);
    _alarms.removeWhere((a) => a.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> _scheduleAlarmNotif(AlarmModel alarm) async {
    const androidDetails = AndroidNotificationDetails(
      'sdes_alarm',
      'SDOES Alarms',
      channelDescription: 'SDOES wake-up alarms',
      importance: Importance.max,
      priority: Priority.max,
      fullScreenIntent: true,
      playSound: true,
      enableVibration: true,
      category: AndroidNotificationCategory.alarm,
    );
    const details = NotificationDetails(android: androidDetails);
    final int notifId = alarm.id.hashCode.abs() % 10000;
    await _notifs.show(
      notifId,
      '⏰ SDOES Alarm',
      'Hey ${alarm.userName}! Wake up! ${alarm.label}',
      details,
    );
  }

  Future<void> _cancelAlarmNotif(AlarmModel alarm) async {
    final int notifId = alarm.id.hashCode.abs() % 10000;
    await _notifs.cancel(notifId);
  }

  Future<void> speakResult(String status, int score) async {
    try {
      await _tts.speak('$status. Your focus score is $score out of 100.');
    } catch (error) {
      debugPrint('Speech unavailable: $error');
    }
  }

  Future<void> speakAlarm(String userName, String label) async {
    await _tts.speak('Hey $userName, Wake up! $label. Time to start your day!');
  }
}
