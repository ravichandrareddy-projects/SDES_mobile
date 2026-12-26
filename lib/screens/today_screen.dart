import '../widgets/session_summary.dart';
import 'focus_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../providers/app_state.dart';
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

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppStateProvider>();
    final schedule = context.watch<ScheduleProvider>();
    final settings = context.watch<SettingsProvider>();
    final perms = context.watch<SystemPermissionsProvider>();
    final profile = context.watch<UserProfileProvider>();
    final tutorial = context.read<TutorialProvider>();
    final current = schedule.current(DateTime.now());
    final featured = schedule.activeOrNextFocusBlock();
    final sessions = schedule.blocks.where((b) => !b.isCompleted && b != featured);
    void open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    void edit([ScheduleBlock? b]) => open(ScheduleDetailScreen(block: b));
    final warning = schedule.warning ??
        (!perms.blockingReady
            ? 'Set up app blocking'
            : !perms.notification
                ? 'Enable focus notifications'
                : !perms.exactAlarm
                    ? 'Allow exact alarms for on-time starts'
                    : null);
    return Scaffold(
      backgroundColor: SDESColors.bg,
      body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
            children: [
              Row(children: [
                Expanded(
                    child: Text(DateFormat('EEEE, d MMMM').format(DateTime.now()),
                        style: SDESFonts.body(
                            size: 14, weight: FontWeight.w600, color: SDESColors.textSecondary))),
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
              Text('${app.greeting}, ${profile.name}',
                  style: SDESFonts.display(size: 26, weight: FontWeight.w800)),
              const SizedBox(height: 20),
              if (current == null) const SessionSummary(),
              FocusCard(key: tutorial.keyFor('today_timer_card')),
              if (current != null && schedule.reports.isNotEmpty) ...[
                const SizedBox(height: 14),
                const SessionSummary()
              ],
              if (settings.alwaysBlockedPackages.isNotEmpty)
                TextButton(
                    onPressed: () => open(const AppRestrictionsScreen()),
                    child:
                        Text('Always blocked, even after Stop · ${settings.alwaysBlockedPackages.length}')),
              if (warning != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.info_outline, color: SDESColors.amber),
                  title: Text(warning, style: SDESFonts.body(size: 14, weight: FontWeight.w600)),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => open(const PermissionsSetupScreen()),
                ),
              const SizedBox(height: 14),
              Row(children: [
                Expanded(child: Text('Up next', style: SDESFonts.display(size: 20, weight: FontWeight.w800))),
                TextButton.icon(
                    onPressed: () => edit(), icon: const Icon(Icons.add), label: const Text('Add session')),
              ]),
              if (sessions.isEmpty)
                Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                        featured == null
                            ? 'Choose a goal, a time and the apps you want to pause.'
                            : 'No other sessions planned.',
                        style: SDESFonts.body(size: 14, color: SDESColors.textSecondary))),
              for (final b in sessions.take(4))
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
