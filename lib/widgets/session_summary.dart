import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../providers/schedule_provider.dart';
import '../theme/sdes_theme.dart';

class SessionSummary extends StatelessWidget {
  const SessionSummary({super.key, this.day});
  final DateTime? day;

  static String _time(int ms) {
    final seconds = ms ~/ 1000;
    if (seconds < 60) return '${seconds}s';
    if (seconds % 60 == 0) return '${seconds ~/ 60}m';
    return '${seconds ~/ 60}m ${seconds % 60}s';
  }

  @override
  Widget build(BuildContext context) {
    final history = context.watch<ScheduleProvider>().reports;
    final latest = history
        .where((r) => day == null || DateUtils.isSameDay(day, DateTime.fromMillisecondsSinceEpoch(r.end)))
        .firstOrNull;
    if (latest == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            useSafeArea: true,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => FractionallySizedBox(
              heightFactor: .76,
              child: ListView(padding: const EdgeInsets.fromLTRB(24, 0, 24, 32), children: [
                Text('Session reports', style: SDESFonts.display()),
                const SizedBox(height: 8),
                Text(
                    'Your score is the percentage of the planned focus time you completed. Pauses and breaks are excluded.',
                    style: SDESFonts.body(size: 14, color: SDESColors.textSecondary)),
                for (final r in history) ...[
                  const SizedBox(height: 20),
                  Text(DateFormat('MMM d · h:mm a').format(DateTime.fromMillisecondsSinceEpoch(r.end)),
                      style: SDESFonts.body(size: 13, color: SDESColors.textMuted)),
                  const SizedBox(height: 6),
                  _ReportRow(report: r),
                  const SizedBox(height: 8),
                  Text('Goal: ${r.title}', style: SDESFonts.body(size: 14)),
                  const Divider(height: 24),
                ],
              ]),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _ReportRow(report: latest),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: Text(latest.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: SDESFonts.body(size: 13, color: SDESColors.textSecondary))),
                const SizedBox(width: 10),
                Text('View reports',
                    style: SDESFonts.body(size: 13, color: SDESColors.violet, weight: FontWeight.w700)),
                const Icon(Icons.chevron_right, size: 17, color: SDESColors.violet),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

class _ReportRow extends StatelessWidget {
  const _ReportRow({required this.report});
  final SessionReport report;

  @override
  Widget build(BuildContext context) {
    final accent = report.stopped ? SDESColors.violet : SDESColors.cyanLight;
    return Row(children: [
      SizedBox.square(
          dimension: 62,
          child: Stack(alignment: Alignment.center, children: [
            Positioned.fill(
                child: CircularProgressIndicator(
                    value: report.score / 100,
                    strokeWidth: 5,
                    backgroundColor: SDESColors.bgDeep,
                    color: accent,
                    strokeCap: StrokeCap.round)),
            Text('${report.score}%', style: SDESFonts.display(size: 16, color: accent)),
          ])),
      const SizedBox(width: 16),
      Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(report.status, style: SDESFonts.display(size: 18)),
        const SizedBox(height: 4),
        Text('${SessionSummary._time(report.focused)} of ${SessionSummary._time(report.planned)} focused',
            style: SDESFonts.body(size: 13, color: SDESColors.textSecondary)),
        if (report.attempts != null)
          Text('Blocked attempts · ${report.attempts}',
              style: SDESFonts.body(size: 13, color: SDESColors.textSecondary)),
      ])),
    ]);
  }
}
