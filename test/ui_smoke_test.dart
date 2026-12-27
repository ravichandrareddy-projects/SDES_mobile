import 'package:sdes_companion/screens/settings_screen.dart';
import 'package:sdes_companion/widgets/reward_art.dart';
import 'package:flutter/services.dart';
import 'package:sdes_companion/screens/coin_shop.dart';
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

  testWidgets('Purpose cards lead to a simplified social Home and can switch back to goals', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_wrap(const OnboardingScreen()));
    await tester.tap(find.text('Social media control'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open social controls'));
    await tester.pumpAndSettle();
    expect(find.text('Take a scroll break'), findsOneWidget);
    expect(find.byType(ScheduleScreen, skipOffstage: false), findsNothing);
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    expect(find.text('Change mode'), findsOneWidget);
    expect(find.text('Quick Add Block'), findsNothing);
    await tester.tap(find.text('Change mode'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Goals & discipline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goals & discipline'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Learn Python');
    await tester.tap(find.text('Start on my phone'));
    await tester.pumpAndSettle();
    expect(find.text('Learn Python'), findsOneWidget);
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('compact Home shows metrics and navigates weeks and dates', (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(_wrap(const TodayScreen()));
    expect(find.byType(SdesCoin), findsOneWidget);
    await tester.tap(find.byType(CoinButton));
    await tester.pumpAndSettle();
    expect(find.text('Ego Coins'), findsOneWidget);
    expect(find.text('Need 2 more'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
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

  testWidgets('buying a cosmetic requires confirmation and re-equipping stays free', (tester) async {
    const bridge = MethodChannel('com.sdes.focus/blocker');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final changes = <List<String>>[];
    messenger.setMockMethodCallHandler(bridge, (call) async {
      expect(call.method, 'egoEffects');
      changes.add(List<String>.from(call.arguments));
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(bridge, null));
    await tester.pumpWidget(_wrap(const CoinShop()));
    final ctx = tester.element(find.byType(CoinShop));
    final provider = ctx.read<ScheduleProvider>();
    final yesterday = DateUtils.addDaysToDate(DateTime.now(), -1);
    provider.history.record(SessionReport('demo', 'Study', yesterday.millisecondsSinceEpoch, 100, 94, true));
    await tester.pumpWidget(_wrap(const CoinShop()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unlock').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(provider.coins, 3);
    await tester.tap(find.text('Unlock').first);
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Unlock')));
    await tester.pumpAndSettle();
    expect(provider.coins, 1);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Equip'));
    await tester.pumpAndSettle();
    expect(provider.coins, 1);
    expect(find.text('Equipped'), findsOneWidget);
    expect(changes, [
      ['sparks'],
      <String>[],
      ['sparks']
    ]);
  });

  testWidgets('Back unwinds pages and tab history before leaving Home', (tester) async {
    await tester.pumpWidget(_wrap(const MainNavigation()));
    final ctx = tester.element(find.byType(MainNavigation));
    final tutorial = ctx.read<TutorialProvider>()..cancelPendingTimers();
    Future<void> visit(String tab) async {
      await tester.tap(find.text(tab).last);
      await tester.pump();
      tutorial.dismissContextualPrompt();
      await tester.pump(const Duration(milliseconds: 400));
    }

    Future<void> back() async {
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
    }

    await visit('Schedule');
    await visit('Shield');
    await visit('More');
    Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await back();
    expect(find.byType(MoreScreen), findsOneWidget);
    await back();
    expect(find.byType(AppRestrictionsScreen), findsOneWidget);
    await back();
    expect(find.byType(ScheduleScreen), findsOneWidget);
    await back();
    expect(find.byType(TodayScreen), findsOneWidget);
    expect(ModalRoute.of(ctx)!.popDisposition, RoutePopDisposition.bubble);
    await visit('More');
    await visit('Home');
    expect(ModalRoute.of(ctx)!.popDisposition, RoutePopDisposition.bubble);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Testing is separate from Preferences and has no live controls', (tester) async {
    await tester.pumpWidget(_wrap(const SettingsScreen()));
    expect(find.text('MY PROFILE'), findsOneWidget);
    expect(find.text('3D PREVIEW'), findsNothing);
    await tester.tap(find.text('Testing'));
    await tester.pumpAndSettle();
    expect(find.text('Astra'), findsOneWidget);
    expect(find.text('3D preview unavailable'), findsOneWidget);
    expect(find.text('Start now'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('MY PROFILE'), findsOneWidget);
  });

  testWidgets('flame flickers on earned days and stops for reduced motion', (tester) async {
    await tester.pumpWidget(_wrap(const StreakFlame()));
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(
        _wrap(const MediaQuery(data: MediaQueryData(disableAnimations: true), child: StreakFlame())));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    await tester.pumpWidget(_wrap(const StreakFlame(active: false)));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
  });

  final screens = <String, Widget>{
    'MainNavigation': const MainNavigation(),
    'CoinShop': const CoinShop(),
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
