import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import 'schedule_detail_screen.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Color _blockColor(String color) {
    switch (color) {
      case 'violet': return SDESColors.violet;
      case 'cyan': return SDESColors.cyan;
      case 'emerald': return SDESColors.emerald;
      case 'amber': return SDESColors.amber;
      case 'rose': return SDESColors.rose;
      default: return SDESColors.violet;
    }
  }

  bool _isSessionActive(ScheduleBlock b) {
    try {
      final fmt = DateFormat('h:mm a');
      final now = DateTime.now();
      final start = fmt.parse(b.startTime);
      final end = fmt.parse(b.endTime);
      final startDt = DateTime(now.year, now.month, now.day, start.hour, start.minute);
      final endDt = DateTime(now.year, now.month, now.day, end.hour, end.minute);
      return now.isAfter(startDt) && now.isBefore(endDt);
    } catch (_) { return false; }
  }

  int _totalFocusMinutes(List<ScheduleBlock> blocks) {
    int total = 0;
    final fmt = DateFormat('h:mm a');
    for (final b in blocks) {
      if (b.blockType == 'break') continue;
      try {
        final start = fmt.parse(b.startTime);
        final end = fmt.parse(b.endTime);
        final diff = end.hour * 60 + end.minute - (start.hour * 60 + start.minute);
        if (diff > 0) total += diff;
      } catch (_) {}
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ScheduleProvider>(
      builder: (context, schedule, _) {
        final blocks = schedule.blocks;
        final totalMin = _totalFocusMinutes(blocks);
        final totalH = totalMin ~/ 60;
        final totalM = totalMin % 60;
        final focusLabel = totalH > 0
            ? (totalM > 0 ? '${totalH}h ${totalM}m focus today' : '${totalH}h focus today')
            : (totalM > 0 ? '${totalM}m focus today' : 'No focus blocks today');

        return CosmicBackground(
          child: SafeArea(
            child: Column(
              children: [
                const SDESStatusBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Schedule', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 26, fontWeight: FontWeight.w800, color: SDESColors.textPrimary)),
                          Text(focusLabel, style: const TextStyle(fontFamily: 'Inter', fontSize: 12, color: SDESColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: blocks.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 56, color: SDESColors.textMuted.withOpacity(0.4)),
                              const SizedBox(height: 16),
                              const Text('No schedules yet', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 18, color: SDESColors.textMuted)),
                              const SizedBox(height: 8),
                              const Text('Tap the + button to create your first schedule', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.textMuted), textAlign: TextAlign.center),
                            ],
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                          itemCount: blocks.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (ctx, i) {
                            final b = blocks[i];
                            final color = _blockColor(b.color);
                            final active = _isSessionActive(b);
                            return _ScheduleCard(
                              block: b,
                              color: color,
                              isActive: active,
                              onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => ScheduleDetailScreen(block: b))),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ScheduleCard extends StatelessWidget {
  final ScheduleBlock block;
  final Color color;
  final bool isActive;
  final VoidCallback onTap;

  const _ScheduleCard({required this.block, required this.color, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: isActive ? color.withOpacity(0.1) : SDESColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActive ? color.withOpacity(0.6) : SDESColors.borderSlate,
            width: isActive ? 1.5 : 1,
          ),
          boxShadow: isActive ? [
            BoxShadow(color: color.withOpacity(0.15), blurRadius: 12, spreadRadius: 1),
          ] : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Start time
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    block.startTime.split(' ')[0],
                    style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 16, fontWeight: FontWeight.w800, color: isActive ? color : SDESColors.textPrimary),
                  ),
                  Text(
                    block.startTime.contains(' ') ? block.startTime.split(' ')[1] : '',
                    style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: isActive ? color.withOpacity(0.7) : SDESColors.textMuted),
                  ),
                ],
              ),
            ),
            // Left accent bar
            Container(width: 3, height: 40, margin: const EdgeInsets.symmetric(horizontal: 12), decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(4))),
            // Name + Category
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(block.title, style: const TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 14, fontWeight: FontWeight.w700, color: SDESColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(block.category, style: TextStyle(fontFamily: 'Inter', fontSize: 11, color: SDESColors.textMuted)),
                      if (isActive) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: color.withOpacity(0.2), borderRadius: BorderRadius.circular(6)),
                          child: Text('ACTIVE', style: TextStyle(fontFamily: 'JetBrainsMono', fontSize: 8, fontWeight: FontWeight.w700, color: color)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            // End time
            SizedBox(
              width: 64,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    block.endTime.split(' ')[0],
                    style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 14, fontWeight: FontWeight.w600, color: SDESColors.textSecondary),
                  ),
                  Text(
                    block.endTime.contains(' ') ? block.endTime.split(' ')[1] : '',
                    style: const TextStyle(fontFamily: 'JetBrainsMono', fontSize: 10, color: SDESColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Completion tick
            Container(
              width: 28, height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: block.isCompleted ? SDESColors.emerald.withOpacity(0.15) : Colors.transparent,
                border: Border.all(
                  color: block.isCompleted ? SDESColors.emerald : SDESColors.borderSlate,
                  width: 2,
                ),
              ),
              child: block.isCompleted
                  ? const Icon(Icons.check_rounded, size: 16, color: SDESColors.emerald)
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}