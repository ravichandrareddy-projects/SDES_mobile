import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sdes_companion/providers/settings_provider.dart';
import 'package:sdes_companion/providers/schedule_provider.dart';
import 'package:sdes_companion/providers/app_state.dart';
import 'package:sdes_companion/services/desktop_sync_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ScheduleProvider plans;
  late SettingsProvider settings;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.sdes.focus/blocker'), (call) async => null);
    settings = SettingsProvider();
    await settings.init();
    plans = ScheduleProvider();
    await plans.init(settings: settings);
  });
  tearDown(() {
    plans.dispose();
    settings.dispose();
  });

  test('Social mode isolates its timer, keeps saved plans and restores preference', () async {
    final start = DateTime.now().add(const Duration(days: 1));
    await plans.addBlock(
        ScheduleBlock(id: 'goal', title: 'Python', category: 'Work', startTime: '9:00 AM', endTime: '9:45 AM')
          ..start = start
          ..end = start.add(const Duration(minutes: 45)));
    await settings.choosePurpose(socialOnly: true, laptop: true, extension: true);
    expect(settings.isMobileOnly, true);
    expect(plans.blocks, isEmpty);
    expect(plans.plan(DateTime.now())['windows'], isEmpty);
    await settings.selectSocialApps(['social.app']);
    await plans.startSocialPause(30);
    final active = plans.current(DateTime.now())!;
    expect(active.end.difference(active.start), const Duration(minutes: 30));
    expect(plans.appsFor(active), ['social.app']);
    expect((plans.plan(DateTime.now())['windows'] as List).length, 1);
    final restored = SettingsProvider();
    await restored.init();
    expect(restored.socialOnly, true);
    expect(restored.socialApps, ['social.app']);
    await plans.stopCurrent();
    expect(plans.plan(DateTime.now())['windows'], isEmpty);
    await settings.choosePurpose(socialOnly: false, laptop: false, extension: false);
    expect(plans.blocks.single.title, 'Python');
    restored.dispose();
  });

  test('Goals mode also offers quick pauses without overriding a planned session', () async {
    await settings.selectSocialApps(['chat']);
    final start = DateTime.now().add(const Duration(minutes: 22));
    await plans.addBlock(
        ScheduleBlock(id: 'goal', title: 'Python', category: 'Work', startTime: '9:00 AM', endTime: '9:45 AM')
          ..start = start
          ..end = start.add(const Duration(minutes: 45)));
    await plans.startSocialPause(30);
    expect(plans.current(DateTime.now()), isNull);
    await plans.startSocialPause(15);
    expect(plans.current(DateTime.now())!.source, 'social');
    await plans.stopSocialPause();
    expect(plans.blocks.single.title, 'Python');
  });

  test('Live desktop calendar rows have one timer and stay stopped across heartbeats', () async {
    await settings.choosePurpose(socialOnly: false, laptop: true, extension: false);
    final snap = DesktopSyncSnapshot(
        isActive: true,
        scheduleId: 8,
        taskName: 'Learn',
        endTimeMs: DateTime.now().add(const Duration(minutes: 40)).millisecondsSinceEpoch,
        todaySchedule: const [
          DesktopSyncedBlock(
              id: 'desktop_8', title: 'Learn', startTime12h: '12:00 AM', endTime12h: '11:59 PM')
        ]);
    await plans.syncDesktop(snap);
    expect(plans.blocks.length, 1);
    await plans.stopCurrent();
    await plans.syncDesktop(snap);
    expect(plans.current(DateTime.now()), isNull);
    await settings.setDeviceScope(useDesktop: false, useExtension: false);
    await plans.syncDesktop(snap);
    expect(plans.blocks, isEmpty);
  });

  test('A phone import echoed by the laptop keeps one local copy and app rules', () async {
    await settings.setDeviceScope(useDesktop: true, useExtension: false);
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 9);
    await plans.addBlock(ScheduleBlock(
        id: 'local',
        title: 'Python',
        category: 'Work',
        startTime: '9:00 AM',
        endTime: '9:45 AM',
        customApps: true,
        blockedApps: ['chat'])
      ..start = start
      ..end = start.add(const Duration(minutes: 45)));
    expect(plans.blocks.single.desktopPayload()['startTime'], '09:00');
    await plans.syncDesktop(const DesktopSyncSnapshot(isActive: false, todaySchedule: [
      DesktopSyncedBlock(id: 'desktop_42', title: 'Python', startTime12h: '9:00 AM', endTime12h: '9:45 AM')
    ]));
    expect(plans.blocks.single.id, 'local');
    expect(plans.blocks.single.blockedApps, ['chat']);
    expect(plans.pendingForLaptop(start.subtract(const Duration(hours: 1))), isEmpty);
  });

  test('Desktop QR pairs, exchanges heartbeat, appends and stops network calls on mobile only', () async {
    final app = AppStateProvider();
    final calls = <String>[];
    await http.runWithClient(() async {
      final c = DesktopSyncService.parsePairingPayload(
          'sdes://pair?host=192.168.1.25&port=4721&token=test&name=Study')!;
      expect((await app.pairAndConnect(c)).ok, true);
      expect(app.isConnected, true);
      final result = await DesktopSyncService.pushAiScheduleToDesktop(
          c,
          [
            {'taskName': 'Test'}
          ],
          replaceToday: false);
      expect(result.ok, true);
      app.setSyncEnabled(false);
      final before = calls.length;
      expect((await app.syncNow()).ok, false);
      expect(calls.length, before);
      expect(calls, containsAll(['/health', '/api/mobile-heartbeat', '/api/mobile-import-schedule']));
    },
        () => MockClient((req) async {
              calls.add(req.url.path);
              if (req.url.path == '/health') return http.Response('{"deviceName":"Study"}', 200);
              expect(req.headers['Authorization'], 'Bearer test');
              if (req.url.path == '/api/mobile-import-schedule')
                expect(jsonDecode(req.body)['replaceToday'], false);
              return http.Response('{"desktopName":"Study","isActive":false,"todaySchedule":[]}', 200);
            }));
    app.dispose();
  });
}
