import 'coin_shop.dart';
import '../providers/ego_inventory.dart';
import '../widgets/session_summary.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../providers/focus_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'app_restrictions_screen.dart';
import 'schedule_detail_screen.dart';
import 'permissions_setup_screen.dart';
import 'break_screen.dart';

class FocusScreen extends StatelessWidget {
  const FocusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<FocusProvider>().state;
    final schedule = context.watch<ScheduleProvider>();
    final block = schedule.activeOrNextFocusBlock();
    return Scaffold(
      appBar: AppBar(title: const Text('Focus timer')),
      body: SafeArea(
          child: ListView(padding: const EdgeInsets.all(20), children: [
        if (state == FocusState.ended || state == FocusState.idle) const SessionSummary(),
        const FocusCard(),
        if (schedule.warning != null || !context.watch<SystemPermissionsProvider>().blockingReady)
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text(schedule.warning ?? 'Set up App Shield to block apps'),
            onTap: () =>
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PermissionsSetupScreen())),
          ),
        if (block != null && block.tasks.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('Your goal', style: SDESFonts.display(size: 18)),
          for (final task in block.tasks)
            ListTile(
                contentPadding: EdgeInsets.zero, leading: const Icon(Icons.arrow_forward), title: Text(task)),
        ],
      ])),
    );
  }
}

class FocusCard extends StatelessWidget {
  const FocusCard({super.key});

  @override
  Widget build(BuildContext context) {
    final focus = context.watch<FocusProvider>();
    final schedule = context.watch<ScheduleProvider>();
    final settings = context.watch<SettingsProvider>();
    final perms = context.watch<SystemPermissionsProvider>();
    final running = focus.state == FocusState.running;
    final paused = focus.state == FocusState.paused || focus.state == FocusState.break_;
    final block = schedule.activeOrNextFocusBlock();
    final remaining = running || paused
        ? focus.remaining
        : block == null
            ? Duration.zero
            : schedule.durationForBlock(block);
    final clock = Duration(seconds: (remaining.inMilliseconds / 1000).ceil())
        .toString()
        .split('.')
        .first
        .padLeft(8, '0');
    final count = block == null ? settings.activeBlockedPackages.length : schedule.appsFor(block).length;
    final all = block == null ? settings.blockAllDuringFocus : schedule.blocksAll(block);
    final upcoming = block != null && !running && !paused;
    final until = block?.start.difference(DateTime.now()).inSeconds ?? 0;
    final preview = until > 3600
        ? 'Starts automatically · ${remaining.inMinutes} min'
        : until < 60
            ? 'Starting in less than a minute'
            : 'Starts in ${(until / 60).ceil()} min · ${remaining.inMinutes} min session';
    const mint = Color(0xff79efcd);
    const ink = SDESColors.ink;
    void open(Widget page) => Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    void edit([ScheduleBlock? b]) => open(ScheduleDetailScreen(block: b));
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
          gradient: schedule.inventory.equipped(EgoItem.aurora) ? auroraGradient : SDESColors.cosmicGradient,
          borderRadius: BorderRadius.circular(30)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(running ? Icons.timelapse_rounded : Icons.schedule_rounded, size: 18, color: mint),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  running
                      ? 'Focusing until ${block?.endTime ?? ""}'
                      : paused
                          ? 'Paused · ends at ${block?.endTime ?? ""}'
                          : block == null
                              ? 'QUICK PLAN'
                              : '${block.dayLabel} · ${block.startTime} – ${block.endTime}',
                  style: SDESFonts.body(size: 13, color: mint, weight: FontWeight.w700))),
          if (block != null)
            IconButton(
                tooltip: 'Edit session',
                color: Colors.white,
                iconSize: 19,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints.tightFor(width: 40, height: 40),
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => edit(block)),
        ]),
        const SizedBox(height: 6),
        Text(block?.title ?? 'What’s your next goal?',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: SDESFonts.display(size: 22, weight: FontWeight.w700, color: Colors.white)),
        const SizedBox(height: 5),
        if (block == null)
          Text(
              'Choose a time and the apps you want to pause. We’ll remind you five minutes before focus starts.',
              style: SDESFonts.body(size: 14, color: const Color(0xffded9ff)))
        else if (upcoming) ...[
          const SizedBox(height: 6),
          Row(children: [
            Icon(perms.notification ? Icons.notifications_active_outlined : Icons.notifications_off_outlined,
                color: mint, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(preview,
                    style: SDESFonts.body(size: 14, weight: FontWeight.w600, color: Colors.white))),
          ]),
          if (perms.notification && until >= 300)
            Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text('Reminder 5 min before focus',
                    style: SDESFonts.body(size: 13, color: const Color(0xffded9ff)))),
        ] else ...[
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(clock,
                  style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 62,
                      letterSpacing: -2,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      fontFeatures: [FontFeature.tabularFigures()]))),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: focus.progressPercent,
            minHeight: 5,
            borderRadius: BorderRadius.circular(8),
            color: mint,
            backgroundColor: Colors.white24,
          ),
        ],
        TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: const Color(0xffded9ff), padding: EdgeInsets.zero),
          onPressed: () => block?.customApps == true ? edit(block) : open(const AppRestrictionsScreen()),
          icon: const Icon(Icons.shield_outlined, size: 17),
          label: Text(Platform.isIOS
              ? 'Screen Time selection'
              : all
                  ? 'Block all with exceptions'
                  : count == 0
                      ? 'Choose apps to block'
                      : '$count selected for focus'),
        ),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
              child: FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: mint,
                foregroundColor: ink,
                minimumSize: const Size(0, 52),
                padding: const EdgeInsets.symmetric(horizontal: 10)),
            onPressed: () {
              if (running) {
                focus.pauseFocus();
              } else if (block == null) {
                edit();
              } else if (!perms.blockingReady) {
                open(const PermissionsSetupScreen());
              } else {
                schedule.startNow(block);
              }
            },
            child: Text(
                running
                    ? 'Pause'
                    : paused
                        ? 'Resume'
                        : block == null
                            ? 'Create schedule'
                            : !perms.blockingReady
                                ? 'Set up shield'
                                : 'Start now',
                style: const TextStyle(fontWeight: FontWeight.bold)),
          )),
          if (running || paused) ...[
            IconButton(
                tooltip: 'Take a break',
                color: Colors.white,
                onPressed: () => open(const BreakScreen()),
                icon: const Icon(Icons.coffee_outlined)),
            TextButton.icon(
                onPressed: focus.endFocus,
                style: TextButton.styleFrom(foregroundColor: const Color(0xffffb8be)),
                icon: const Icon(Icons.stop_rounded),
                label: const Text('Stop')),
          ],
        ]),
      ]),
    );
  }
}
