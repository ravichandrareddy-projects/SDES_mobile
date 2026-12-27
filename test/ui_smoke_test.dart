import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sdes_companion/theme/sdes_theme.dart';
import 'package:sdes_companion/providers/app_state.dart';
import 'package:sdes_companion/providers/focus_provider.dart';
import 'package:sdes_companion/providers/schedule_provider.dart';
import 'package:sdes_companion/providers/settings_provider.dart';
import 'package:sdes_companion/providers/user_profile_provider.dart';
import 'package:sdes_companion/providers/alarm_provider.dart';
import 'package:sdes_companion/providers/reminder_provider.dart';
import 'package:sdes_companion/providers/system_permissions_provider.dart';
import 'package:sdes_companion/providers/device_admin_provider.dart';
import 'package:sdes_companion/providers/cloud_auth_provider.dart';
import 'package:sdes_companion/providers/tutorial_provider.dart';
import 'package:sdes_companion/screens/today_screen.dart';
import 'package:sdes_companion/screens/schedule_screen.dart';
import 'package:sdes_companion/screens/app_restrictions_screen.dart';
import 'package:sdes_companion/screens/more_screen.dart';
import 'package:sdes_companion/screens/focus_screen.dart';
import 'package:sdes_companion/screens/onboarding_screen.dart';
import 'package:sdes_companion/screens/permissions_setup_screen.dart';
import 'package:sdes_companion/screens/ai_schedule_bridge_sheet.dart';
import 'package:sdes_companion/screens/connection_center_screen.dart';
import 'package:sdes_companion/screens/main_navigation.dart';

Widget _wrap(Widget child) {
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppStateProvider()),
      ChangeNotifierProvider(create: (_) => FocusProvider()),
      ChangeNotifierProvider(create: (_) => ScheduleProvider()),
      ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ChangeNotifierProvider(create: (_) => UserProfileProvider()),
      ChangeNotifierProvider(create: (_) => AlarmProvider()),
      ChangeNotifierProvider(create: (_) => ReminderProvider()),
      ChangeNotifierProvider(create: (_) => SystemPermissionsProvider()),
      ChangeNotifierProvider(create: (_) => DeviceAdminProvider()),
      ChangeNotifierProvider(create: (_) => CloudAuthProvider()),
      ChangeNotifierProvider(create: (_) => TutorialProvider()),
    ],
    child: MaterialApp(
      theme: SDESTheme.lightTheme,
      home: child,
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('compact Home shows metrics and navigates weeks and dates', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_wrap(const TodayScreen()));
    await tester.tap(find.text('Day score'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Day score compares'), findsOneWidget);
    await tester.tap(find.byTooltip('Next week'));
    await tester.pumpAndSettle();
    expect(find.text('Today'), findsOneWidget);
    await tester.tap(find.text('Add session'));
    await tester.pumpAndSettle();
    expect(find.text('Create Schedule'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  final screens = <String, Widget>{
    'MainNavigation': const MainNavigation(),
    'TodayScreen': const TodayScreen(),
    'ScheduleScreen': const ScheduleScreen(),
    'AppRestrictionsScreen': const AppRestrictionsScreen(),
    'MoreScreen': const MoreScreen(),
    'FocusScreen': const FocusScreen(),
    'OnboardingScreen': const OnboardingScreen(),
    'PermissionsSetupScreen': const PermissionsSetupScreen(),
    'AiScheduleBridgeSheet': const AiScheduleBridgeSheet(),
    'ConnectionCenterScreen': const ConnectionCenterScreen(),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} renders standalone with zero Flutter errors', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrap(entry.value));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
    });
  }
}
