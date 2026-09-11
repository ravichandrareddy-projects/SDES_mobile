import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/app_state.dart';
import '../providers/focus_provider.dart';
import '../providers/user_profile_provider.dart';
import '../providers/schedule_provider.dart';
import 'focus_screen.dart';
import 'schedule_detail_screen.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer4<AppStateProvider, FocusProvider, UserProfileProvider, ScheduleProvider>(
      builder: (context, app, focus, profile, schedule, _) {
        // Get today's schedule blocks sorted by start time
        final now = DateTime.now();
        final todayBlocks = schedule.blocks.where((b) {
          // Show all blocks (they are for today since we don't store date yet)
          return !b.isCompleted;
        }).toList();

        // Find active block = one whose time window contains now
        ScheduleBlock? activeBlock;
        final fmt = DateFormat('h:mm a');
        for (final b in todayBlocks) {
          try {
            final s = fmt.parse(b.startTime);
            final e = fmt.parse(b.endTime);
            final start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
            final end = DateTime(now.year, now.month, now.day, e.hour, e.minute);
            if (now.isAfter(start) && now.isBefore(end)) {
              activeBlock = b;
              break;
            }
          } catch (_) {}
        }

        // Next upcoming block
        ScheduleBlock? nextBlock;
        for (final b in todayBlocks) {
          if (b == activeBlock) continue;
          try {
            final s = fmt.parse(b.startTime);
            final start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
            if (start.isAfter(now)) {
              nextBlock = b;
              break;
            }
          } catch (_) {}
        }

        return CosmicBackground(
          child: SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SDESStatusBar(),

                // ── Header ────────────────────────────────────────────
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              _PulsingDot(color: SDESColors.cyan),
                              const SizedBox(width: 6),
                              Text(
                                '${app.greeting}, ${profile.name}',
                                style: const TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: SDESColors.cyan,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            children: [
                              const Text('Home',
                                  style: TextStyle(
                                    fontFamily: 'SpaceGrotesk',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: SDESColors.textPrimary,
                                  )),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: SDESColors.surface,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: SDESColors.borderSlate),
                                ),
                                child: Text(app.currentDate,
                                    style: const TextStyle(
                                        fontFamily: 'JetBrainsMono',
                                        fontSize: 9,
                                        color: SDESColors.textMuted)),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const Spacer(),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: SDESColors.surface,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: SDESColors.borderSlate),
                        ),
                        child: const Stack(
                          alignment: Alignment.center,
                          children: [
                            Icon(Icons.notifications_outlined,
                                size: 18, color: SDESColors.textSecondary),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SDESBadge(
                        text: app.syncStatus,
                        color: app.isConnected
                            ? SDESColors.emerald
                            : SDESColors.textMuted,
                        fontSize: 8,
                        pulsing: app.isConnected,
                      ),
                    ],
                  ),
                ),

                // ── Body ──────────────────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),

                        // Stats row
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStatCard(
                                label: 'Focus Score',
                                value: '${app.disciplineScore}%',
                                color: SDESColors.violet,
                                icon: Icons.bolt_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MiniStatCard(
                                label: 'Streak',
                                value: '${app.streak}d',
                                color: SDESColors.amber,
                                icon: Icons.local_fire_department_rounded,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MiniStatCard(
                                label: 'Violations',
                                value: '${app.violations}',
                                color: SDESColors.crimson,
                                icon: Icons.warning_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // ── Active session card ──────────────────────
                        if (activeBlock != null)
                          _ActiveSessionCard(block: activeBlock, focus: focus)
                        else
                          _NoActiveSession(nextBlock: nextBlock),
                        const SizedBox(height: 16),

                        // ── Today's schedule list ────────────────────
                        if (todayBlocks.isNotEmpty) ...[
                          Row(
                            children: [
                              const Text(
                                "Today's Schedule",
                                style: TextStyle(
                                  fontFamily: 'SpaceGrotesk',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: SDESColors.textPrimary,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                '${todayBlocks.length} block${todayBlocks.length == 1 ? '' : 's'}',
                                style: const TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 10,
                                  color: SDESColors.textMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...todayBlocks.map((b) => _ScheduleBlockTile(
                                block: b,
                                isActive: b == activeBlock,
                                focus: focus,
                              )),
                        ] else ...[
                          // Empty state
                          GlassCard(
                            child: Column(
                              children: [
                                const SizedBox(height: 20),
                                Icon(Icons.calendar_today_outlined,
                                    size: 40,
                                    color: SDESColors.textMuted.withOpacity(0.5)),
                                const SizedBox(height: 12),
                                const Text(
                                  'No schedule for today',
                                  style: TextStyle(
                                    fontFamily: 'SpaceGrotesk',
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: SDESColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                const Text(
                                  'Create a schedule block to start your focus session',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 12,
                                    color: SDESColors.textMuted,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                SDESButton(
                                  label: 'CREATE SCHEDULE',
                                  icon: Icons.add_rounded,
                                  isSmall: true,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            const ScheduleDetailScreen()),
                                  ),
                                ),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                      ],
                    ),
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

// ─────────────────────────────────────────────────────────────────────────────

class _ActiveSessionCard extends StatelessWidget {
  final ScheduleBlock block;
  final FocusProvider focus;
  const _ActiveSessionCard({required this.block, required this.focus});

  Color _blockColor() {
    switch (block.color) {
      case 'cyan': return SDESColors.cyan;
      case 'emerald': return SDESColors.emerald;
      case 'amber': return SDESColors.amber;
      case 'rose': return SDESColors.rose;
      default: return SDESColors.violet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _blockColor();
    return GestureDetector(
      onTap: () {
        if (focus.state != FocusState.running) {
          focus.setTask(
            block.title,
            '${block.startTime} — ${block.endTime}',
            _blockDuration(block),
          );
          focus.setBlockedApps(block.blockedApps);
        }
        Navigator.push(
          context, MaterialPageRoute(builder: (_) => const FocusScreen()));
      },
      child: GlassCard(
        borderColor: color.withOpacity(0.5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SDESBadge(
                    text: '● ACTIVE NOW',
                    color: SDESColors.emerald,
                    fontSize: 8,
                    pulsing: true),
                const Spacer(),
                Text(
                  '${block.startTime} — ${block.endTime}',
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 9,
                    color: SDESColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              block.title,
              style: const TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: SDESColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              block.category,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 12,
                color: color,
              ),
            ),
            const SizedBox(height: 14),
            // Timer
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: SDESColors.bgDeep.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: SDESColors.borderSlate),
              ),
              child: Column(
                children: [
                  Text(
                    focus.remainingFormatted,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: SDESColors.textPrimary,
                    ),
                  ),
                  const Text(
                    'remaining',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 10,
                      color: SDESColors.textMuted,
                      letterSpacing: 1,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SDESButton(
              label: focus.state == FocusState.running
                  ? 'PAUSE FOCUS'
                  : 'START FOCUS',
              icon: focus.state == FocusState.running
                  ? Icons.pause_rounded
                  : Icons.play_arrow_rounded,
              gradient: [color, color.withOpacity(0.7)],
              onTap: () {
                if (focus.state != FocusState.running) {
                  // Set task from the active block
                  focus.setTask(
                    block.title,
                    '${block.startTime} — ${block.endTime}',
                    _blockDuration(block),
                  );
                  focus.setBlockedApps(block.blockedApps);
                  focus.startFocus();
                } else {
                  focus.pauseFocus();
                }
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const FocusScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  Duration _blockDuration(ScheduleBlock b) {
    try {
      final fmt = DateFormat('h:mm a');
      final s = fmt.parse(b.startTime);
      final e = fmt.parse(b.endTime);
      final startMins = s.hour * 60 + s.minute;
      final endMins = e.hour * 60 + e.minute;
      final diff = endMins - startMins;
      return Duration(minutes: diff > 0 ? diff : diff + 24 * 60);
    } catch (_) {
      return const Duration(hours: 1);
    }
  }
}

class _NoActiveSession extends StatefulWidget {
  final ScheduleBlock? nextBlock;
  const _NoActiveSession({this.nextBlock});

  @override
  State<_NoActiveSession> createState() => _NoActiveSessionState();
}

class _NoActiveSessionState extends State<_NoActiveSession> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    // Tick every second so the "in Xh Ym Zs" countdown is live.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(_NoActiveSession old) {
    super.didUpdateWidget(old);
    if (old.nextBlock?.id != widget.nextBlock?.id && mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  /// "in 2h 14m" / "in 05m 12s" / "starting now…" / null when unknown.
  String? _countdownText() {
    final b = widget.nextBlock;
    if (b == null) return null;
    try {
      final now = DateTime.now();
      final s = DateFormat('h:mm a').parse(b.startTime);
      final start =
          DateTime(now.year, now.month, now.day, s.hour, s.minute);
      final diff = start.difference(now);
      if (diff.isNegative || diff.inSeconds <= 0) return 'starting now…';
      final h = diff.inHours;
      final m = diff.inMinutes.remainder(60);
      final sec = diff.inSeconds.remainder(60);
      if (h > 0) return 'in ${h}h ${m}m';
      if (m > 0) {
        return 'in ${m.toString().padLeft(2, '0')}m ${sec.toString().padLeft(2, '0')}s';
      }
      return 'in ${sec}s';
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.nextBlock;
    final countdown = _countdownText();
    return GlassCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: SDESColors.violet.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.timer_outlined,
                color: SDESColors.violet, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'No active session',
                  style: TextStyle(
                    fontFamily: 'SpaceGrotesk',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: SDESColors.textPrimary,
                  ),
                ),
                if (b != null) ...[
                  Text(
                    'Next: ${b.title} at ${b.startTime}',
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: SDESColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    countdown != null ? 'Starts $countdown' : '',
                    style: const TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: SDESColors.cyan,
                    ),
                  ),
                ] else
                  const Text(
                    'Create a schedule to get started',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 11,
                      color: SDESColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScheduleBlockTile extends StatelessWidget {
  final ScheduleBlock block;
  final bool isActive;
  final FocusProvider focus;
  const _ScheduleBlockTile(
      {required this.block, required this.isActive, required this.focus});

  Color _blockColor() {
    switch (block.color) {
      case 'cyan': return SDESColors.cyan;
      case 'emerald': return SDESColors.emerald;
      case 'amber': return SDESColors.amber;
      case 'rose': return SDESColors.rose;
      default: return SDESColors.violet;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _blockColor();
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => ScheduleDetailScreen(block: block)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(
          color: isActive
              ? color.withOpacity(0.08)
              : SDESColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isActive ? color.withOpacity(0.4) : SDESColors.borderSlate,
            width: isActive ? 1.5 : 1,
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // Color bar
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              block.title,
                              style: const TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: SDESColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  '${block.startTime} – ${block.endTime}',
                                  style: const TextStyle(
                                    fontFamily: 'JetBrainsMono',
                                    fontSize: 9,
                                    color: SDESColors.textMuted,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                SDESBadge(
                                    text: block.category,
                                    color: color,
                                    fontSize: 8),
                                if (block.blockedApps.isNotEmpty) ...[
                                  const SizedBox(width: 6),
                                  SDESBadge(
                                    text:
                                        '${block.blockedApps.length} blocked',
                                    color: SDESColors.crimson,
                                    fontSize: 8,
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isActive)
                        SDESBadge(
                            text: 'ACTIVE',
                            color: SDESColors.emerald,
                            fontSize: 8,
                            pulsing: true),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _c,
        builder: (_, __) => Opacity(
          opacity: 0.4 + _c.value * 0.6,
          child: Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
                shape: BoxShape.circle, color: widget.color),
          ),
        ),
      );
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _MiniStatCard(
      {required this.label,
      required this.value,
      required this.color,
      required this.icon});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontFamily: 'SpaceGrotesk',
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: color)),
          Text(label,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 9,
                  color: SDESColors.textMuted)),
        ],
      ),
    );
  }
}
