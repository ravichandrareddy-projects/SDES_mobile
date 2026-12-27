import 'coin_shop.dart';
import '../providers/ego_inventory.dart';
import '../widgets/session_summary.dart';
import 'focus_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import 'dart:async';
import '../widgets/focus_week.dart';
import '../providers/user_profile_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../providers/tutorial_provider.dart';
import '../widgets/tutorial_hub_sheet.dart';
import 'app_restrictions_screen.dart';
import 'schedule_detail_screen.dart';
import 'connection_center_screen.dart';
import 'permissions_setup_screen.dart';
import 'ai_schedule_bridge_sheet.dart';

class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  DateTime? selection;
  late final Timer clock;
  @override
  void initState() {
    super.initState();
    clock = Timer.periodic(const Duration(minutes: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    clock.cancel();
    super.dispose();
  }

  void select(DateTime day) {
    final today = DateTime.now();
    if (day.year < 2000 || day.year > today.year + 5) return;
    setState(() => selection = DateUtils.isSameDay(day, today) ? null : DateUtils.dateOnly(day));
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final day = selection ?? today;
    final isToday = day == today;
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    final schedule = context.watch<ScheduleProvider>();
    final settings = context.watch<SettingsProvider>();
    final perms = context.watch<SystemPermissionsProvider>();
    final profile = context.watch<UserProfileProvider>();
    final tutorial = context.read<TutorialProvider>();
    final current = schedule.current(now);
    final featured = current ?? (isToday ? schedule.activeOrNextFocusBlock() : null);
    final sessions = schedule.blocks
        .where((b) => !b.isCompleted && b != featured && DateUtils.isSameDay(b.start, day))
        .toList();
    void open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    void edit([ScheduleBlock? b]) => open(ScheduleDetailScreen(block: b, initialDate: isToday ? null : day));
    Future<void> calendar() async {
      final d = await showDatePicker(
          context: context,
          initialDate: day,
          firstDate: DateTime(2000),
          lastDate: DateTime(now.year + 5, 12, 31));
      if (mounted && d != null) select(d);
    }

    final warning = schedule.warning ??
        (!perms.blockingReady
            ? 'Set up app blocking'
            : !perms.notification
                ? 'Enable focus notifications'
                : !perms.exactAlarm
                    ? 'Allow exact alarms for on-time starts'
                    : null);
    return Scaffold(
      backgroundColor: schedule.inventory.equipped(EgoItem.aurora) ? const Color(0xffe6f7f4) : SDESColors.bg,
      body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(children: [
                Expanded(
                    child: Text('$greeting, ${profile.name}',
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: SDESFonts.display(size: 22))),
                IconButton(
                  key: tutorial.keyFor('today_mode_pill'),
                  tooltip: settings.isMobileOnly ? 'Shield setup' : 'Desktop connection',
                  icon: Icon(settings.isMobileOnly ? Icons.phonelink_ring_outlined : Icons.devices),
                  onPressed: () => open(settings.isMobileOnly
                      ? const PermissionsSetupScreen()
                      : const ConnectionCenterScreen()),
                ),
                IconButton(
                    tooltip: 'Guides',
                    onPressed: () => TutorialHubSheet.open(context),
                    icon: const Icon(Icons.help_outline_rounded)),
              ]),
              if (profile.goal.trim().isNotEmpty)
                Container(
                    margin: const EdgeInsets.only(top: 6, bottom: 4),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        gradient: const LinearGradient(colors: [Color(0xff362870), Color(0xff6049c8)])),
                    child: Row(children: [
                      const Icon(Icons.flag_rounded, color: Color(0xffa8f9dc)),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('MY GOAL',
                            style:
                                SDESFonts.mono(size: 10, letterSpacing: 1.4, color: const Color(0xffb5f6e9))),
                        Text(profile.goal,
                            style: SDESFonts.display(size: 18, color: Colors.white),
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis)
                      ]))
                    ])),
              Row(children: [
                Expanded(
                    child: InkWell(
                        onTap: calendar,
                        child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            child: Row(children: [
                              const Icon(Icons.calendar_today_outlined, size: 16, color: SDESColors.violet),
                              const SizedBox(width: 7),
                              Flexible(
                                  child: Text(DateFormat('EEE, d MMM yyyy').format(day),
                                      style: SDESFonts.body(
                                          size: 14, color: SDESColors.violet, weight: FontWeight.w700))),
                              const Icon(Icons.expand_more, size: 19, color: SDESColors.violet),
                            ])))),
                if (isToday) const CoinButton(),
                if (!isToday) TextButton(onPressed: () => select(today), child: const Text('Today')),
                IconButton(
                    tooltip: 'Previous week',
                    onPressed: () => select(DateUtils.addDaysToDate(day, -7)),
                    icon: const Icon(Icons.chevron_left)),
                IconButton(
                    tooltip: 'Next week',
                    onPressed: () => select(DateUtils.addDaysToDate(day, 7)),
                    icon: const Icon(Icons.chevron_right)),
              ]),
              FocusWeek(day: day, schedule: schedule, onDay: select),
              const SizedBox(height: 16),
              if (isToday || current != null) ...[
                FocusCard(key: tutorial.keyFor('today_timer_card')),
                const SizedBox(height: 12),
              ],
              SessionSummary(day: day),
              if (settings.alwaysBlockedPackages.isNotEmpty)
                TextButton(
                    onPressed: () => open(const AppRestrictionsScreen()),
                    child:
                        Text('Always blocked, even after Stop · ${settings.alwaysBlockedPackages.length}')),
              if (warning != null && isToday)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline, color: SDESColors.amber),
                  title: Text(warning, style: SDESFonts.body(size: 14, weight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(const PermissionsSetupScreen()),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(
                    child: Text(isToday ? 'Today’s plan' : DateFormat('EEEE').format(day),
                        style: SDESFonts.display(size: 20, weight: FontWeight.w800))),
                if (!day.isBefore(today))
                  TextButton.icon(
                      onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('Add session')),
              ]),
              if (sessions.isEmpty)
                Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                        day.isBefore(today)
                            ? 'No more sessions on this date.'
                            : featured != null && DateUtils.isSameDay(featured.start, day)
                                ? 'No other sessions planned.'
                                : 'No sessions planned for this day.',
                        style: SDESFonts.body(size: 14, color: SDESColors.textSecondary))),
              for (final b in sessions)
                Card(
                  color: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    onTap: () => edit(b),
                    leading: Icon(b.isBreak ? Icons.coffee_outlined : Icons.radio_button_checked,
                        color: b.isBreak ? SDESColors.amber : SDESColors.violet),
                    title: Text(b.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SDESFonts.body(size: 15, weight: FontWeight.w700)),
                    subtitle: Text('${b.dayLabel} · ${b.startTime} – ${b.endTime}'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              const SizedBox(height: 12),
              ListTile(
                key: tutorial.keyFor('today_ai_card'),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                tileColor: SDESColors.bgDeep,
                leading: const Icon(Icons.auto_awesome, color: SDESColors.violet),
                title: const Text('Plan with AI'),
                trailing: const Icon(Icons.arrow_forward_rounded),
                onTap: () {
                  tutorial.notifyAction('opened_ai_sheet');
                  AiScheduleBridgeSheet.open(context);
                },
              ),
            ],
          )),
    );
  }
}
