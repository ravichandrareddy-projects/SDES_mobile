import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/system_permissions_provider.dart';
import '../theme/sdes_theme.dart';
import 'app_picker_screen.dart';
import 'permissions_setup_screen.dart';
import 'screen_time_screen.dart';

class SocialHome extends StatefulWidget {
  const SocialHome({super.key});
  @override
  State<SocialHome> createState() => _SocialHomeState();
}

class _SocialHomeState extends State<SocialHome> {
  static const ocean = Color(0xff143a42), mint = Color(0xff94efd1);
  int minutes = 30;
  Future<void> choose() async {
    final settings = context.read<SettingsProvider>();
    if (Platform.isIOS) {
      final picked = await pickScreenTimeApps(context, settings.socialSelection);
      if (picked != null) await settings.selectSocialApps([], iosSelection: picked);
    } else {
      final apps = await Navigator.push<List<String>>(
          context, MaterialPageRoute(builder: (_) => AppPickerScreen(initialSelected: settings.socialApps)));
      if (apps != null) await settings.selectSocialApps(apps);
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = context.watch<ScheduleProvider>();
    final settings = context.watch<SettingsProvider>();
    final permission = context.watch<SystemPermissionsProvider>();
    final active =
        schedule.blocks.where((b) => b.source == 'social' && b.contains(DateTime.now())).firstOrNull;
    final conflict = schedule.socialConflict(minutes);
    void start() {
      if (conflict != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(
                'This overlaps ' + conflict.title + '. Choose a shorter pause or wait for it to finish.')));
        return;
      }
      schedule.startSocialPause(minutes);
    }

    final selected = settings.socialApps;
    final names = settings.installedApps.where((a) => selected.contains(a.packageName)).map((a) => a.name);
    final ready = Platform.isIOS ? settings.socialSelection != null : selected.isNotEmpty;
    final access = Platform.isIOS || permission.blockingReady;
    final ios = Platform.isIOS;
    final count = selected.length.toString();
    final locked = settings.installedApps.where((a) => a.blockAlways).toList();
    Future<void> setup() async {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()));
      await permission.refresh();
    }

    return Scaffold(
        appBar: settings.socialOnly
            ? null
            : AppBar(title: const Text('Social pause'), backgroundColor: const Color(0xfff1f7f6)),
        backgroundColor: const Color(0xfff1f7f6),
        body: SafeArea(
            bottom: false,
            child: ListView(padding: const EdgeInsets.fromLTRB(20, 21, 20, 24), children: [
              Text('SOCIAL MEDIA CONTROL',
                  style: SDESFonts.mono(
                      size: 11,
                      color: const Color(0xff13786a),
                      letterSpacing: 1.35,
                      weight: FontWeight.w700)),
              const SizedBox(height: 8),
              Text(active == null ? 'Take a scroll break' : 'Enjoy the quiet',
                  style: SDESFonts.display(size: 28, weight: FontWeight.w800)),
              const SizedBox(height: 18),
              Container(
                  decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      gradient: const LinearGradient(
                          colors: [ocean, Color(0xff126660)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight)),
                  padding: const EdgeInsets.fromLTRB(17, 24, 17, 18),
                  child: Column(children: [
                    SizedBox.square(
                        dimension: 184,
                        child: Stack(alignment: Alignment.center, children: [
                          Positioned.fill(child: _Dial(active: active, minutes: minutes)),
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(active == null ? Icons.notifications_paused_rounded : Icons.shield_rounded,
                                color: mint, size: 28),
                            if (active == null)
                              Text(minutes.toString(),
                                  style: SDESFonts.display(size: 49, color: Colors.white))
                            else
                              _Countdown(block: active),
                            Text(active == null ? 'minutes' : 'remaining',
                                style: SDESFonts.body(size: 14, color: mint))
                          ])
                        ])),
                    const SizedBox(height: 19),
                    if (active == null)
                      Wrap(spacing: 7, runSpacing: 8, alignment: WrapAlignment.center, children: [
                        for (final m in [15, 30, 60, 120])
                          ChoiceChip(
                              showCheckmark: false,
                              color: WidgetStatePropertyAll(minutes == m ? mint : const Color(0xff335d61)),
                              side: BorderSide.none,
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              labelStyle: SDESFonts.body(
                                  size: 14,
                                  color: minutes == m ? ocean : Colors.white,
                                  weight: FontWeight.w700),
                              label: Text(m < 60 ? '$m min' : '${m ~/ 60} h'),
                              selected: m == minutes,
                              onSelected: (_) => setState(() => minutes = m))
                      ])
                    else
                      Text('Apps unlock at ' + DateFormat.jm().format(active.end),
                          style: SDESFonts.body(size: 15, color: Colors.white)),
                    const SizedBox(height: 16),
                    SizedBox(
                        height: 53,
                        width: double.infinity,
                        child: FilledButton(
                            style:
                                FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: ocean),
                            onPressed: active != null
                                ? schedule.stopSocialPause
                                : !ready
                                    ? choose
                                    : !access
                                        ? setup
                                        : start,
                            child: Text(
                                active != null
                                    ? 'Stop pause'
                                    : !ready
                                        ? 'Choose apps'
                                        : !access
                                            ? 'Set up blocking'
                                            : 'Start pause',
                                style: SDESFonts.display(size: 16, color: ocean)))),
                  ])),
              const SizedBox(height: 17),
              Card(
                  elevation: 0,
                  color: Colors.white,
                  margin: EdgeInsets.zero,
                  child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 17, vertical: 9),
                      leading: const CircleAvatar(
                          backgroundColor: Color(0xffdef3ed), child: Icon(Icons.apps_rounded, color: ocean)),
                      title: Text(
                          ios
                              ? 'Screen Time selection'
                              : ready
                                  ? '$count selected'
                                  : 'Your apps',
                          style: SDESFonts.display(size: 17)),
                      subtitle: Text(
                          !ready
                              ? 'Pick the apps you want to pause'
                              : names.isEmpty
                                  ? 'Saved on this device'
                                  : names.join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis),
                      trailing: active == null ? const Icon(Icons.chevron_right_rounded) : null,
                      onTap: active == null ? choose : null)),
              if (!access || schedule.warning != null)
                ListTile(
                    leading: const Icon(Icons.info_outline),
                    contentPadding: EdgeInsets.zero,
                    title: Text(schedule.warning ??
                        'Allow usage access and display over apps to block distractions.'),
                    onTap: ios ? choose : setup),
              if (locked.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Always blocked', style: SDESFonts.display(size: 18)),
                const Text('These stay locked after the timer. Tap a lock to release it.'),
                for (final app in locked)
                  ListTile(
                      title: Text(app.name),
                      trailing: IconButton(
                          tooltip: 'Unlock ' + app.name,
                          icon: const Icon(Icons.lock_rounded),
                          onPressed: () => settings.toggleAlwaysBlock(app.packageName)))
              ],
              const SizedBox(height: 16),
              Text('Only selected apps pause. Your calls and phone controls stay available.',
                  style: SDESFonts.body(size: 13, height: 1.44, color: SDESColors.textSecondary),
                  textAlign: TextAlign.center)
            ])));
  }
}

class _Dial extends StatelessWidget {
  final ScheduleBlock? active;
  final int minutes;
  const _Dial({required this.active, required this.minutes});
  @override
  Widget build(BuildContext context) {
    final b = active;
    final remaining = b?.end.difference(DateTime.now()).inMilliseconds ?? 0;
    final ratio = b == null ? minutes / 120 : remaining / b.end.difference(b.start).inMilliseconds;
    return TweenAnimationBuilder<double>(
        key: ValueKey(b?.id),
        tween: Tween(begin: b == null ? 0 : ratio, end: b == null ? ratio : 0),
        duration: Duration(milliseconds: b == null ? 360 : remaining.clamp(0, 86400000)),
        builder: (_, v, __) => CircularProgressIndicator(
            value: v.clamp(0, 1),
            strokeWidth: 8,
            strokeCap: StrokeCap.round,
            backgroundColor: Colors.white12,
            color: _SocialHomeState.mint));
  }
}

class _Countdown extends StatefulWidget {
  final ScheduleBlock block;
  const _Countdown({required this.block});
  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown> {
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final seconds = (widget.block.end.difference(DateTime.now()).inMilliseconds / 1000).ceil().clamp(0, 7200);
    return Text('${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
        style: SDESFonts.display(size: 36, color: Colors.white));
  }
}
