import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/app_state.dart';
import 'providers/focus_provider.dart';
import 'providers/schedule_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/user_profile_provider.dart';
import 'providers/alarm_provider.dart';
import 'providers/reminder_provider.dart';
import 'providers/system_permissions_provider.dart';
import 'providers/device_admin_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Keep system status bar (top) and nav buttons (bottom) always visible
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light, // white icons on dark bg
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Pre-initialize providers that need async setup
  final userProfile = UserProfileProvider();
  await userProfile.load();

  final scheduleProvider = ScheduleProvider();
  await scheduleProvider.init();

  final alarmProvider = AlarmProvider();
  await alarmProvider.init();

  final reminderProvider = ReminderProvider();
  await reminderProvider.init();

  final systemPermissions = SystemPermissionsProvider();
  // Best-effort warm-up; UI also refreshes on resume.
  try {
    await systemPermissions.refresh();
  } catch (_) {}

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateProvider()),
        ChangeNotifierProvider(create: (_) => FocusProvider()),
        ChangeNotifierProvider.value(value: scheduleProvider),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider.value(value: userProfile),
        ChangeNotifierProvider.value(value: alarmProvider),
        ChangeNotifierProvider.value(value: reminderProvider),
        ChangeNotifierProvider.value(value: systemPermissions),
        ChangeNotifierProvider(create: (_) => DeviceAdminProvider()),
      ],
      child: const SDESApp(),
    ),
  );
}
