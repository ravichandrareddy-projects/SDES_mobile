import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

enum NotifType { reminder, whatsGood, focusStart, focusEnd, gracePeriod, scheduleAlert }

extension NotifTypeExtension on NotifType {
  String get prefix {
    switch (this) {
      case NotifType.reminder:
        return '🔔';
      case NotifType.whatsGood:
        return '🌟';
      case NotifType.focusStart:
        return '🎯';
      case NotifType.focusEnd:
        return '✅';
      case NotifType.gracePeriod:
        return '⏰';
      case NotifType.scheduleAlert:
        return '📅';
    }
  }
}

class ReminderModel {
  final String id;
  String title;
  String message;
  int hour;
  int minute;
  String urgency; // 'critical', 'high', 'medium', 'low'
  bool isEnabled;
  bool isRepeating;
  List<bool> repeatDays;
  String? whatsGoodMessage;
  NotifType? notifType;
  int? notifColorValue;

  ReminderModel({
    required this.id,
    required this.title,
    required this.message,
    required this.hour,
    required this.minute,
    this.urgency = 'medium',
    this.isEnabled = true,
    this.isRepeating = false,
    List<bool>? repeatDays,
    this.whatsGoodMessage,
    this.notifType,
    this.notifColorValue,
  }) : repeatDays = repeatDays ?? List.filled(7, true);

  String get timeString {
    final h = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    final m = minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  Color get notifColor {
    if (notifColorValue != null) return Color(notifColorValue!);
    switch (notifType) {
      case NotifType.reminder:
        return Colors.cyan;
      case NotifType.whatsGood:
        return Colors.indigo;
      case NotifType.focusStart:
        return Colors.green;
      case NotifType.focusEnd:
        return Colors.amber;
      case NotifType.gracePeriod:
        return Colors.purple;
      case NotifType.scheduleAlert:
        return Colors.teal;
      default:
        return Colors.cyan;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'hour': hour,
        'minute': minute,
        'urgency': urgency,
        'isEnabled': isEnabled,
        'isRepeating': isRepeating,
        'repeatDays': repeatDays,
        'whatsGoodMessage': whatsGoodMessage,
        'notifType': notifType?.toString().split('.').last,
        'notifColorValue': notifColorValue,
      };

  factory ReminderModel.fromJson(Map<String, dynamic> j) => ReminderModel(
        id: j['id'],
        title: j['title'],
        message: j['message'] ?? j['title'],
        hour: j['hour'],
        minute: j['minute'],
        urgency: j['urgency'],
        isEnabled: j['isEnabled'],
        isRepeating: j['isRepeating'],
        repeatDays:
            List<bool>.from(j['repeatDays'] ?? List.filled(7, true)),
        whatsGoodMessage: j['whatsGoodMessage'],
        notifType: j['notifType'] != null
            ? NotifType.values.firstWhere(
                (e) => e.toString().split('.').last == j['notifType'],
                orElse: () => NotifType.reminder,
              )
            : null,
        notifColorValue: j['notifColorValue'] is int
            ? j['notifColorValue'] as int
            : null,
      );
}

class ReminderProvider extends ChangeNotifier {
  List<ReminderModel> _reminders = [];
  final FlutterLocalNotificationsPlugin _notifs =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _notificationsGranted = false;
  bool _exactAlarmsGranted = false;

  List<ReminderModel> get reminders => _reminders;
  int get activeCount => _reminders.where((r) => r.isEnabled).length;
  bool get notificationsGranted => _notificationsGranted;
  bool get exactAlarmsGranted => _exactAlarmsGranted;

  Future<void> init() async {
    if (_initialized) return;
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    await _notifs.initialize(
      const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (details) {
        // Notification tapped — app is already in foreground or will open.
        // Route to SDES home screen (handled at app level).
        debugPrint('Notification tapped: ${details.payload}');
      },
    );
    // Android 13+: must ask at runtime or notifications stay blocked
    // (this is the prompt the old build never showed).
    await requestPostNotifications();
    await requestExactAlarms();
    await _load();
    _initialized = true;
  }

  /// Shows the system "Allow notifications?" dialog. No new packages needed —
  /// uses flutter_local_notifications' built-in request.
  Future<bool> requestPostNotifications() async {
    try {
      final androidImpl = _notifs.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestNotificationsPermission();
      _notificationsGranted = granted ?? true;
    } catch (_) {
      _notificationsGranted = false;
    }
    notifyListeners();
    return _notificationsGranted;
  }

  /// Android 12+: exact alarms need a separate grant for on-time timers.
  Future<bool> requestExactAlarms() async {
    try {
      final androidImpl = _notifs.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      final granted = await androidImpl?.requestExactAlarmsPermission();
      _exactAlarmsGranted = granted ?? true;
    } catch (_) {
      _exactAlarmsGranted = false;
    }
    notifyListeners();
    return _exactAlarmsGranted;
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList('reminders') ?? [];
    _reminders =
        raw.map((s) => ReminderModel.fromJson(jsonDecode(s))).toList();
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
        'reminders', _reminders.map((r) => jsonEncode(r.toJson())).toList());
  }

  Future<void> addReminder(ReminderModel r) async {
    _reminders.add(r);
    if (r.isEnabled) await _scheduleNotif(r);
    await _save();
    notifyListeners();
  }

  Future<void> toggleReminder(String id) async {
    final idx = _reminders.indexWhere((r) => r.id == id);
    if (idx >= 0) {
      _reminders[idx].isEnabled = !_reminders[idx].isEnabled;
      if (_reminders[idx].isEnabled) {
        await _scheduleNotif(_reminders[idx]);
      } else {
        await _cancelNotif(_reminders[idx]);
      }
      await _save();
      notifyListeners();
    }
  }

  Future<void> scheduleWhatsGoodNotif() async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();
    final r = ReminderModel(
      id: id,
      title: 'Whats Good',
      message: 'What\'s good! Check out what\'s new in SDES.',
      hour: now.hour,
      minute: now.minute + 5,
      urgency: 'medium',
      isEnabled: true,
      isRepeating: false,
      whatsGoodMessage: 'Whats good! Stay focused and keep building.',
      notifType: NotifType.whatsGood,
    );
    await addReminder(r);
  }

  Future<void> scheduleFocusStartNotif() async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();
    final r = ReminderModel(
      id: id,
      title: 'Focus Start',
      message: 'Start your focus session now!',
      hour: now.hour,
      minute: now.minute,
      urgency: 'high',
      isEnabled: true,
      isRepeating: false,
      notifType: NotifType.focusStart,
    );
    await addReminder(r);
  }

  Future<void> scheduleFocusEndNotif() async {
    final id = DateTime.now().millisecondsSinceEpoch.toString();
    final now = DateTime.now();
    final r = ReminderModel(
      id: id,
      title: 'Focus End',
      message: 'Great job! Your focus session is complete.',
      hour: now.hour,
      minute: now.minute,
      urgency: 'high',
      isEnabled: true,
      isRepeating: false,
      notifType: NotifType.focusEnd,
    );
    await addReminder(r);
  }

  /// Immediate "session auto-started" announcement (not scheduled).
  Future<void> announceAutoStart(String title, int appCount) async {
    const androidDetails = AndroidNotificationDetails(
      'sdes_schedule',
      'SDES Schedule',
      channelDescription: 'Schedule auto-start alerts',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      enableVibration: true,
      // Tap notification → opens the app (flutter_local_notifications default)
    );
    const details = NotificationDetails(android: androidDetails);
    final int notifId =
        'autostart_${DateTime.now().millisecondsSinceEpoch}'.hashCode.abs() %
            10000;
    await _notifs.show(
      notifId,
      '🎯 Focus auto-started: $title',
      appCount > 0
          ? 'Blocking $appCount app${appCount == 1 ? '' : 's'}. Stay locked in.'
          : 'Session is running. Stay locked in.',
      details,
      payload: 'focus_session',  // distinguishes tap source
    );
  }

  Future<void> deleteReminder(String id) async {
    final r = _reminders.firstWhere((r) => r.id == id);
    await _cancelNotif(r);
    _reminders.removeWhere((r) => r.id == id);
    await _save();
    notifyListeners();
  }

  Future<void> _scheduleNotif(ReminderModel r) async {
    final Color color = r.notifColor;
    final androidDetails = AndroidNotificationDetails(
      'sdes_reminders',
      'SDES Reminders',
      channelDescription: 'SDES focus reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      color: color,
      colorized: true,
      // Tapping the notification opens the app automatically via
      // flutter_local_notifications' default launch behavior.
    );
    final details = NotificationDetails(android: androidDetails);
    final int notifId = r.id.hashCode.abs() % 10000;
    final String prefix = r.notifType?.prefix ?? '🔔';
    final String title = r.whatsGoodMessage != null
        ? '$prefix SDES: ${r.whatsGoodMessage}'
        : '$prefix SDES Reminder: ${r.title}';
    await _notifs.show(
      notifId,
      title,
      r.message,
      details,
      payload: 'reminder:${r.id}',  // tap-to-open with context
    );
  }

  Future<void> _cancelNotif(ReminderModel r) async {
    final int notifId = r.id.hashCode.abs() % 10000;
    await _notifs.cancel(notifId);
  }
}
