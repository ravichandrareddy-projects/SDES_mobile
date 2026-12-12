import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/schedule_provider.dart';
import 'schedule_detail_screen.dart';
import 'ai_schedule_bridge_sheet.dart';

class ScheduleScreen extends StatelessWidget {
  const ScheduleScreen({super.key});

  Color _blockColor(String color) {
    switch (color) {
      case 'cyan':
        return SDESColors.cyanLight;
      case 'emerald':
        return SDESColors.emerald;
      case 'amber':
        return SDESColors.amber;
      case 'rose':
        return SDESColors.rose;
      default:
        return SDESColors.violetLight;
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
      return !now.isBefore(startDt) && now.isBefore(endDt);
    } catch (_) {
      return false;
    }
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
            : (totalM > 0 ? '${totalM}m focus today' : 'No focus blocks scheduled');

        return CosmicBackground(
          child: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Schedule', style: SDESFonts.display(size: 26, weight: FontWeight.w800)),
                            Text(focusLabel, style: SDESFonts.body(size: 12, color: SDESColors.textMuted)),
                          ],
                        ),
                      ),
                      SDESButton(
                        label: 'AI Plan',
                        icon: Icons.auto_awesome_rounded,
                        isSmall: true,
                        onTap: () => AiScheduleBridgeSheet.open(context),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: blocks.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: GlassCard(
                              padding: const EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.calendar_today_rounded,
                                      size: 46, color: SDESColors.cyanLight.withOpacity(0.65)),
                                  const SizedBox(height: 14),
                                  Text('No schedule blocks yet',
                                      style: SDESFonts.display(size: 18, weight: FontWeight.w700)),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Generate a strict focus schedule with ChatGPT, Gemini, Grok, Claude, or Kimi — or add a block manually.',
                                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 16),
                                  SDESButton(
                                    label: 'GENERATE WITH AI (FREE)',
                                    icon: Icons.auto_awesome_rounded,
                                    isSmall: true,
                                    onTap: () => AiScheduleBridgeSheet.open(context),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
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
                              onTap: () => Navigator.push(
                                ctx,
                                MaterialPageRoute(builder: (_) => ScheduleDetailScreen(block: b)),
                              ),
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

  const _ScheduleCard({
    required this.block,
    required this.color,
    required this.isActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final startParts = block.startTime.split(' ');
    final endParts = block.endTime.split(' ');

    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      borderRadius: 20,
      borderColor: isActive ? color.withOpacity(0.65) : SDESColors.glassRim,
      glowColor: isActive ? color : null,
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(
            width: 58,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  startParts.first,
                  style: SDESFonts.mono(
                    size: 15,
                    weight: FontWeight.w800,
                    color: isActive ? color : SDESColors.textPrimary,
                  ),
                ),
                Text(
                  startParts.length > 1 ? startParts[1] : '',
                  style: SDESFonts.mono(size: 10, color: SDESColors.textMuted),
                ),
              ],
            ),
          ),
          Container(
            width: 3.5,
            height: 44,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: color.withOpacity(0.55), blurRadius: 8)],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title,
                  style: SDESFonts.display(size: 15, weight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(block.category, style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                    if (isActive) SDESBadge(text: 'ACTIVE', color: color, fontSize: 7.5, pulsing: true),
                    if (block.source == 'desktop')
                      const SDESBadge(text: 'DESKTOP', color: SDESColors.cyanLight, fontSize: 7.5),
                    if (block.source == 'ai')
                      const SDESBadge(text: 'AI', color: SDESColors.violetLight, fontSize: 7.5),
                    if (block.isLaptopStrict)
                      const SDESBadge(text: 'PHONE LOCKED', color: SDESColors.crimson, fontSize: 7.5),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                endParts.first,
                style: SDESFonts.mono(size: 13, weight: FontWeight.w700, color: SDESColors.textSecondary),
              ),
              Text(
                endParts.length > 1 ? endParts[1] : '',
                style: SDESFonts.mono(size: 9.5, color: SDESColors.textMuted),
              ),
            ],
          ),
          const SizedBox(width: 10),
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: block.isCompleted ? SDESColors.emerald.withOpacity(0.20) : Colors.transparent,
              border: Border.all(
                color: block.isCompleted ? SDESColors.emerald : Colors.white.withOpacity(0.18),
                width: 1.8,
              ),
            ),
            child: block.isCompleted
                ? const Icon(Icons.check_rounded, size: 15, color: SDESColors.emerald)
                : null,
          ),
        ],
      ),
    );
  }
}
