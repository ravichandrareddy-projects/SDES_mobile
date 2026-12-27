import 'reward_art.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../providers/schedule_provider.dart';
import '../theme/sdes_theme.dart';

class FocusWeek extends StatefulWidget {
  const FocusWeek({super.key, required this.day, required this.schedule, required this.onDay});
  final DateTime day;
  final ScheduleProvider schedule;
  final ValueChanged<DateTime> onDay;
  @override
  State<FocusWeek> createState() => _FocusWeekState();
}

class _FocusWeekState extends State<FocusWeek> {
  bool expanded = false;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final day = widget.day;
    final history = widget.schedule.history;
    final stats = widget.schedule.progressOn(day);
    final duration = Duration(milliseconds: stats.focused);
    final time = duration.inHours > 0
        ? '${duration.inHours}h ${duration.inMinutes % 60}m'
        : duration.inMinutes > 0
            ? '${duration.inMinutes}m'
            : '${duration.inSeconds}s';
    final pendingToday = widget.schedule.progressOn(now).sessions > history.on(now).sessions;
    final streak = history.streak(now, pendingToday: pendingToday);
    Widget mark(DayGrade grade, bool selected, int seed) {
      final faded = selected ? Colors.white38 : const Color(0xffc9c6d8);
      return switch (grade) {
        DayGrade.fire => StreakFlame(size: 20, seed: seed),
        DayGrade.green =>
          Icon(Icons.circle, size: 10, color: selected ? const Color(0xff79efcd) : SDESColors.emerald),
        DayGrade.yellow => const Icon(Icons.circle, size: 10, color: Color(0xffeab308)),
        DayGrade.empty => Icon(Icons.circle_outlined, size: 10, color: faded),
        DayGrade.rest => Icon(Icons.remove, size: 13, color: faded),
      };
    }

    Widget cell(int i) {
      final d = DateUtils.addDaysToDate(day, i + 1 - day.weekday);
      final selected = d == day;
      final today = DateUtils.isSameDay(d, now);
      final progress = widget.schedule.progressOn(d);
      final grade = progress.grade;
      final status = switch (grade) {
        DayGrade.fire => 'Fire day, 94 percent or more',
        DayGrade.green => 'At least half done',
        DayGrade.yellow => 'Under half done',
        DayGrade.empty => 'No focus time yet',
        DayGrade.rest => 'Rest day',
      };
      return Expanded(
          child: Semantics(
              selected: selected,
              button: true,
              label: DateFormat.yMMMMEEEEd().format(d) + ", " + status,
              child: GestureDetector(
                  onTap: () => widget.onDay(d),
                  behavior: HitTestBehavior.opaque,
                  child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                          color: selected
                              ? SDESColors.ink
                              : today
                                  ? SDESColors.bgDeep
                                  : Colors.white,
                          borderRadius: BorderRadius.circular(16)),
                      child: Column(children: [
                        Text(DateFormat('E').format(d)[0],
                            style: SDESFonts.body(
                                size: 11,
                                weight: FontWeight.w600,
                                color: selected ? Colors.white70 : SDESColors.textMuted)),
                        const SizedBox(height: 4),
                        Text('${d.day}',
                            style: SDESFonts.display(
                                size: 16,
                                color: selected
                                    ? Colors.white
                                    : today
                                        ? SDESColors.violet
                                        : SDESColors.ink)),
                        const SizedBox(height: 2),
                        SizedBox(height: 20, child: Center(child: mark(grade, selected, d.day))),
                      ])))));
    }

    Widget metric(Widget icon, String value, String label) => Expanded(
            child: Column(children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                icon,
                const SizedBox(width: 5),
                Text(value, style: SDESFonts.display(size: 19))
              ])),
          const SizedBox(height: 4),
          Text(label,
              textAlign: TextAlign.center,
              style: SDESFonts.body(size: 12, weight: FontWeight.w600, color: SDESColors.textSecondary))
        ]));
    return Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          GestureDetector(
              onHorizontalDragEnd: (e) {
                final v = e.primaryVelocity ?? 0;
                if (v.abs() > 120) widget.onDay(DateUtils.addDaysToDate(day, v < 0 ? 7 : -7));
              },
              child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 10, 8, 12),
                  child: Row(children: List.generate(7, cell)))),
          const Divider(height: 1, indent: 18, endIndent: 18, color: SDESColors.bgDeep),
          InkWell(
              onTap: () => setState(() => expanded = !expanded),
              child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 10),
                  child: Row(children: [
                    metric(StreakFlame(size: 24, active: streak > 0), '$streak', 'Day streak'),
                    metric(const Icon(Icons.timelapse_rounded, color: SDESColors.cyanLight, size: 19), time,
                        'Focused'),
                    metric(const Icon(Icons.track_changes_rounded, color: SDESColors.violetLight, size: 19),
                        stats.score == null ? '—' : '${stats.score}%', 'Day score'),
                    Icon(expanded ? Icons.expand_less : Icons.expand_more,
                        color: SDESColors.textMuted, size: 17)
                  ]))),
          AnimatedSize(
              duration: const Duration(milliseconds: 200),
              child: !expanded
                  ? const SizedBox(width: double.infinity)
                  : Padding(
                      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(
                            '${stats.completed} of ${stats.sessions} sessions completed · ${DateFormat.MMMd().format(day)}',
                            style: SDESFonts.body(size: 14, weight: FontWeight.w700)),
                        const SizedBox(height: 10),
                        LinearProgressIndicator(
                            value: (stats.score ?? 0) / 100,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(4),
                            backgroundColor: SDESColors.bgDeep,
                            color: SDESColors.cyan),
                        const SizedBox(height: 10),
                        Text(
                            'Day score compares logged focus time with the full plan. Fire starts at 94%. Green means 50–93% and yellow means under half. Rest days keep your streak.',
                            style: SDESFonts.body(size: 13, color: SDESColors.textSecondary))
                      ])))
        ]));
  }
}
