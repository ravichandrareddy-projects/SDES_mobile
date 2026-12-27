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
    final stats = history.on(day);
    final duration = Duration(milliseconds: stats.focused);
    final time = duration.inHours > 0
        ? '${duration.inHours}h ${duration.inMinutes % 60}m'
        : duration.inMinutes > 0
            ? '${duration.inMinutes}m'
            : '${duration.inSeconds}s';
    final planned = widget.schedule.blocks
        .where((b) => !b.isCompleted && !b.isBreak)
        .map((b) => DateUtils.dateOnly(b.start))
        .toSet();

    Widget cell(int i) {
      final d = DateUtils.addDaysToDate(day, i + 1 - day.weekday);
      final selected = d == day;
      final today = DateUtils.isSameDay(d, now);
      final done = history.on(d).completed > 0;
      return Expanded(
          child: Semantics(
              selected: selected,
              button: true,
              label: DateFormat.yMMMMEEEEd().format(d),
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
                        const SizedBox(height: 5),
                        Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: done
                                    ? (selected ? const Color(0xff79efcd) : SDESColors.emerald)
                                    : planned.contains(d)
                                        ? (selected ? const Color(0xffc6b5ff) : SDESColors.violetLight)
                                        : Colors.transparent))
                      ])))));
    }

    Widget metric(IconData icon, Color color, String value, String label) => Expanded(
            child: Column(children: [
          FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(icon, color: color, size: 19),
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
                    metric(Icons.local_fire_department_rounded, SDESColors.amber, '${history.streak(now)}',
                        'Day streak'),
                    metric(Icons.timelapse_rounded, SDESColors.cyanLight, time, 'Focused'),
                    metric(Icons.track_changes_rounded, SDESColors.violetLight,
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
                            'Day score compares focused time with planned time for sessions that ended on this date. Finish a focus session each day to keep your streak.',
                            style: SDESFonts.body(size: 13, color: SDESColors.textSecondary))
                      ])))
        ]));
  }
}
