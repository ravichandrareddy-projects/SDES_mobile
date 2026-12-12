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
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.light,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final appState = AppStateProvider();
  await appState.init();

  final settingsProvider = SettingsProvider();
  await settingsProvider.init();

  final userProfile = UserProfileProvider();
  await userProfile.load();

  final scheduleProvider = ScheduleProvider();
  await scheduleProvider.init();

  final alarmProvider = AlarmProvider();
  await alarmProvider.init();

  final reminderProvider = ReminderProvider();
  await reminderProvider.init();

  final systemPermissions = SystemPermissionsProvider();
  try {
    await systemPermissions.refresh();
  } catch (_) {}

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider(create: (_) => FocusProvider()),
        ChangeNotifierProvider.value(value: scheduleProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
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
