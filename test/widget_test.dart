import 'package:sdes_companion/providers/ego_inventory.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sdes_companion/providers/focus_provider.dart';
import 'package:sdes_companion/providers/schedule_provider.dart';
import 'package:sdes_companion/providers/settings_provider.dart';
import 'package:sdes_companion/screens/app_picker_screen.dart';

ScheduleBlock session({String id = 'local', String start = '10:00 AM', String end = '11:00 AM'}) =>
    ScheduleBlock(id: id, title: 'Revision', category: 'Learning', startTime: start, endTime: end);

ScheduleBlock live([String id = 'local']) => session(id: id)
  ..start = DateTime.now().subtract(const Duration(minutes: 2))
  ..end = DateTime.now().add(const Duration(minutes: 10));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.sdes.focus/blocker');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Map<String, dynamic> native;
  late SettingsProvider settings;
  late ScheduleProvider schedule;
  late FocusProvider focus;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'egoEffects') return null;
      if (call.method == 'listApps') {
        return [
          for (final name in ['Photos', 'Video', 'Video Editor']) {'name': name, 'package': 'org.$name'},
        ];
      }
      if (call.method == 'sessionAttempts') {
        return {for (final key in call.arguments) key: 3};
      }
      expect(call.method, 'replacePlan');
      native = jsonDecode(call.arguments);
      return null;
    });
    settings = SettingsProvider();
    await settings.init();
    await settings.scanInstalledAppsInBackground();
    schedule = ScheduleProvider();
    await schedule.init(settings: settings);
    focus = FocusProvider()..bind(schedule);
  });

  tearDown(() {
    focus.dispose();
    schedule.dispose();
    settings.dispose();
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('daily scores and streaks survive report trimming and cross month boundaries', () {
    final history = FocusHistory();
    final today = DateTime(2027, 1, 4);
    for (var i = 1; i <= 35; i++) {
      final end = DateUtils.addDaysToDate(today, -i).millisecondsSinceEpoch;
      history.record(SessionReport('s$i', 'Read', end, 60000, 60000, false));
    }
    history.record(SessionReport('a', 'Write', today.millisecondsSinceEpoch, 180000, 60000, true));
    expect(history.streak(today), 35);
    expect(history.on(today).score, 33);
    expect(history.streak(DateTime(2027, 1, 5)), 0);
    history.record(SessionReport('b', 'Read', today.millisecondsSinceEpoch, 60000, 60000, false));
    final restored = FocusHistory()..restore(history.encode());
    expect(restored.streak(today), 35);
    expect(restored.on(today).score, 50);
    expect(restored.on(today).completed, 1);
  });

  test('daily fire starts at 94 percent and scores below 50 earn nothing', () {
    for (final entry in {0: 0, 49: 0, 50: 2, 93: 2, 94: 3, 99: 3, 100: 3}.entries) {
      final day = FocusDay(planned: 100, focused: entry.key);
      expect(day.coins, entry.value);
      expect(day.grade == DayGrade.fire, entry.key >= 94);
    }
    expect(const FocusDay(planned: 10000, focused: 9399).grade, DayGrade.green);
    final history = FocusHistory();
    final date = DateTime(2027, 1, 8);
    history.record(SessionReport('a', 'Read', date.millisecondsSinceEpoch, 50, 50, false));
    history.record(SessionReport('b', 'Type', date.millisecondsSinceEpoch, 50, 44, true));
    expect(history.streak(date), 1);
    expect(history.earnings(date), isEmpty);
    expect(history.earnings(DateTime(2027, 1, 9)), {'2027-01-08': 3});
    expect(history.earnings(DateTime(2027, 1, 10)), {'2027-01-08': 3});
  });

  test('permanent shop unlocks cannot double spend and survive restart', () async {
    final yesterday = DateUtils.addDaysToDate(DateTime.now(), -1);
    final before = DateUtils.addDaysToDate(yesterday, -1);
    schedule.history.record(SessionReport('a', 'Read', yesterday.millisecondsSinceEpoch, 100, 94, true));
    schedule.history.record(SessionReport('b', 'Write', before.millisecondsSinceEpoch, 100, 75, false));
    await schedule.refresh();
    expect(schedule.coins, 5);
    expect(await schedule.equip(EgoItem.rift, true), isFalse);
    final attempts =
        await Future.wait([schedule.equip(EgoItem.crown, true), schedule.equip(EgoItem.crown, true)]);
    expect(attempts, [true, false]);
    expect(schedule.coins, 2);
    expect(await schedule.equip(EgoItem.crown, false), isTrue);
    expect(await schedule.equip(EgoItem.crown, true), isTrue);
    expect(schedule.coins, 2);
    final restored = ScheduleProvider();
    await restored.init();
    expect(restored.coins, 2);
    expect(restored.inventory.equipped(EgoItem.crown), isTrue);
    expect(await restored.equip(EgoItem.sparks, true), isTrue);
    expect(restored.coins, 0);
    expect(await restored.equip(EgoItem.aurora, true), isFalse);
    restored.dispose();
  });

  test('six perfect days, holiday and eighth day count as seven', () {
    final history = FocusHistory();
    for (final day in [1, 2, 3, 4, 5, 6, 8]) {
      history.record(
          SessionReport('day$day', 'Read', DateTime(2027, 1, day).millisecondsSinceEpoch, 100, 100, false));
    }
    expect(history.on(DateTime(2027, 1, 7)).grade, DayGrade.rest);
    expect(history.streak(DateTime(2027, 1, 7)), 6);
    expect(history.streak(DateTime(2027, 1, 8)), 7);
    expect(history.streak(DateTime(2027, 1, 8), pendingToday: true), 6);
    expect(history.on(DateTime(2027, 1, 8)).withPending(100).grade, DayGrade.green);
    expect(const FocusDay(planned: 100, focused: 49).grade, DayGrade.yellow);
    expect(const FocusDay(planned: 100).grade, DayGrade.empty);
    history.record(SessionReport('bad', 'Read', DateTime(2027, 1, 9).millisecondsSinceEpoch, 100, 0, true));
    expect(history.streak(DateTime(2027, 1, 10)), 0);
  });

  test('status bar choice persists after reopening', () async {
    await settings.setStatusBar('Midnight');
    final restored = SettingsProvider();
    await restored.init();
    expect(restored.barName, 'Midnight');
    restored.dispose();
  });

  test('retained reports migrate into daily totals only once', () async {
    final time = DateTime.now();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('focus_days');
    await prefs.setStringList('focus_reports', [
      jsonEncode(SessionReport('old', 'Read', time.millisecondsSinceEpoch, 2000, 2000, false, 0).toJson())
    ]);
    for (var i = 0; i < 2; i++) {
      final provider = ScheduleProvider();
      await provider.init();
      expect(provider.history.on(time).sessions, 1);
      expect(provider.history.streak(time), 1);
      provider.dispose();
    }
  });

  test('score excludes pause time and early stop is not counted as a completion', () {
    final begin = DateTime(2026, 12, 24, 10);
    final block = session()..resolve(begin);
    block.pause(begin.add(const Duration(minutes: 15)));
    block.begin(begin.add(const Duration(minutes: 30)));
    final report = block.result(stop: begin.add(const Duration(minutes: 45)));
    expect(report.score, 50);
    expect(report.status, 'Timer stopped');
    expect(report.focused, const Duration(minutes: 30).inMilliseconds);
    expect(block.result().score, 75);
    expect(block.result().status, 'Session complete');
  });

  test('reports survive closing and reopening after an early stop', () async {
    final block = live()
      ..trackedFrom = DateTime.now().subtract(const Duration(minutes: 2)).millisecondsSinceEpoch;
    await schedule.addBlock(block);
    await schedule.stopCurrent();
    expect(schedule.reports.single.stopped, true);
    expect(schedule.reports.single.attempts, 3);
    expect(native['reports'].single['stopped'], true);
    expect(focus.completedSessions, 0);
    final restored = ScheduleProvider();
    await restored.init(settings: settings);
    expect(restored.reports.single.key, block.sessionKey);
    expect(restored.reports.single.attempts, 3);
    restored.dispose();
  });

  test('expiry releases blocking and creates exactly one complete report', () async {
    final b = live();
    await schedule.addBlock(b);
    b.end = DateTime.now().subtract(const Duration(seconds: 1));
    b.trackedFrom = b.start.millisecondsSinceEpoch;
    await schedule.refresh();
    await schedule.refresh();
    expect(native['windows'], isEmpty);
    expect(schedule.reports.single.score, 100);
    expect(schedule.reports.single.stopped, false);
  });

  test('overnight windows survive relaunch and end at the exact boundary', () {
    final block = session(start: '11:53 PM', end: '12:03 AM')..resolve(DateTime(2026, 12, 31, 19));
    final saved = ScheduleBlock.fromJson(block.toJson())..resolve(DateTime(2027, 1, 1, 0, 2));
    expect(saved.start, DateTime(2026, 12, 31, 23, 53));
    expect(saved.contains(saved.start), isTrue);
    expect(saved.contains(DateTime(2027, 1, 1, 0, 2, 59)), isTrue);
    expect(saved.contains(DateTime(2027, 1, 1, 0, 3)), isFalse);
  });

  test('a session saved while in progress uses its remaining seconds', () async {
    final block = live()..end = DateTime.now().add(const Duration(seconds: 18));
    await schedule.addBlock(block);
    expect(focus.remaining.inSeconds, lessThanOrEqualTo(18));
    expect(focus.state, FocusState.running);
    expect(native['windows'].single['end'], block.end.millisecondsSinceEpoch);
    expect(schedule.plan(block.end)['windows'], isEmpty);
  });

  test('stop cancels overlaps and survives reloading the same window', () async {
    await schedule.addBlock(live());
    await schedule.addBlock(live('second'));
    await schedule.stopCurrent();
    expect(native['windows'], isEmpty);
    expect(focus.state, FocusState.idle);
    final restored = ScheduleProvider();
    await restored.init(settings: settings);
    expect(restored.activeOrNextFocusBlock(), isNull);
    expect(native['windows'], isEmpty);
    restored.dispose();
  });

  test('pause, resume, delete and break keep the same deadline', () async {
    final block = live();
    final end = block.end;
    await schedule.addBlock(block);
    await schedule.pauseCurrent();
    expect(focus.state, FocusState.paused);
    expect(native['windows'], isEmpty);
    await schedule.startNow(block);
    expect(block.end, end);
    expect(native['windows'], hasLength(1));
    focus.startBreak();
    expect(focus.state, FocusState.break_);
    await schedule.refresh();
    expect(native['windows'], isEmpty);
    focus.skipBreak();
    expect(focus.state, FocusState.paused);
    await schedule.deleteBlock(block.id);
    expect(focus.state, FocusState.idle);
    await schedule.addBlock(live()..blockType = 'break');
    expect(native['windows'], isEmpty);
  });

  test('custom apps replace strict defaults and Always survives Stop alone', () async {
    await settings.setBlockAllDuringFocus(true);
    settings.toggleAlwaysBlock('org.Photos');
    await schedule.addBlock(live()
      ..customApps = true
      ..blockedApps = ['org.Video']);
    expect(native['windows'].single['apps'], ['org.Video']);
    expect(native['windows'].single['blockAll'], false);
    await schedule.stopCurrent();
    expect(native['windows'], isEmpty);
    expect(native['always'], ['org.Photos']);
    settings.toggleAlwaysBlock('org.Photos');
    await schedule.refresh();
    expect(native['always'], isEmpty);
  });

  test('starting early moves the saved window instead of leaving a second alarm', () async {
    final block = session()..resolve(DateTime.now().add(const Duration(days: 1)));
    await schedule.addBlock(block);
    await schedule.startNow(block);
    expect(native['windows'], hasLength(1));
    expect(focus.state, FocusState.running);
    await schedule.stopCurrent();
    expect(native['windows'], isEmpty);
  });

  testWidgets('search, select results, clear results and select all preserve unrelated choices',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(ChangeNotifierProvider.value(
        value: settings, child: const MaterialApp(home: AppPickerScreen(initialSelected: ['org.Photos']))));
    await tester.enterText(find.byType(TextField), 'VIDEO');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select results'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await tester.tap(find.text('Clear results'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Select all'));
    await tester.pumpAndSettle();
    expect(find.text('3 selected'), findsOneWidget);
    await tester.tap(find.text('Clear all'));
    await tester.pumpAndSettle();
    expect(find.text('0 selected'), findsOneWidget);
  });
}
