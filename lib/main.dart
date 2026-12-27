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
import 'providers/cloud_auth_provider.dart';
import 'providers/tutorial_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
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
  await scheduleProvider.init(settings: settingsProvider);

  final alarmProvider = AlarmProvider();
  await alarmProvider.init();
  scheduleProvider.onReport = (report) {
    if (settingsProvider.speakResults &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      alarmProvider.speakResult(report.status, report.score);
    }
  };

  final reminderProvider = ReminderProvider();
  await reminderProvider.init();

  final systemPermissions = SystemPermissionsProvider();
  try {
    await systemPermissions.refresh();
  } catch (_) {}

  final focusProvider = FocusProvider()
    ..onCompleted = appState.completedSession
    ..bind(scheduleProvider);
  final cloudAuthProvider = CloudAuthProvider();
  cloudAuthProvider.bindLocalDataSources(
    downloadedAppsGetter: () =>
        settingsProvider.installedApps.map((a) => {'name': a.name, 'packageName': a.packageName}).toList(),
    blockingActiveGetter: () => focusProvider.state == FocusState.running,
  );
  void updateSync() {
    appState.setSyncEnabled(settingsProvider.useDesktopCompanion);
    cloudAuthProvider.setSyncEnabled(settingsProvider.useDesktopCompanion);
  }
  updateSync();
  settingsProvider.addListener(updateSync);
  await cloudAuthProvider.init();

  final tutorialProvider = TutorialProvider();
  await tutorialProvider.init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: appState),
        ChangeNotifierProvider.value(value: focusProvider),
        ChangeNotifierProvider.value(value: scheduleProvider),
        ChangeNotifierProvider.value(value: settingsProvider),
        ChangeNotifierProvider.value(value: userProfile),
        ChangeNotifierProvider.value(value: alarmProvider),
        ChangeNotifierProvider.value(value: reminderProvider),
        ChangeNotifierProvider.value(value: systemPermissions),
        ChangeNotifierProvider(create: (_) => DeviceAdminProvider()),
        ChangeNotifierProvider.value(value: cloudAuthProvider),
        ChangeNotifierProvider.value(value: tutorialProvider),
      ],
      child: const SDESApp(),
    ),
  );
}
