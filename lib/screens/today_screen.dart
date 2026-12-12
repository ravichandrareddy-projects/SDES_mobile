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
import '../providers/settings_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'focus_screen.dart';
import 'schedule_detail_screen.dart';
import 'connection_center_screen.dart';
import 'reminders_screen.dart';
import 'permissions_setup_screen.dart';
import 'ai_schedule_bridge_sheet.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer5<AppStateProvider, FocusProvider, UserProfileProvider, ScheduleProvider,
        SystemPermissionsProvider>(
      builder: (context, app, focus, profile, schedule, perms, _) {
        final now = DateTime.now();
        final todayBlocks = schedule.blocks.where((b) => !b.isCompleted).toList();
        final fmt = DateFormat('h:mm a');

        ScheduleBlock? activeBlock;
        for (final b in todayBlocks) {
          try {
            final s = fmt.parse(b.startTime);
            final e = fmt.parse(b.endTime);
            final start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
            final end = DateTime(now.year, now.month, now.day, e.hour, e.minute);
            if (!now.isBefore(start) && now.isBefore(end)) {
              activeBlock = b;
              break;
            }
          } catch (_) {}
        }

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
            bottom: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Liquid Glass Header ───────────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${app.greeting}, ${profile.name}'.toUpperCase(),
                              style: SDESFonts.mono(
                                size: 10,
                                weight: FontWeight.w700,
                                color: SDESColors.cyanLight,
                                letterSpacing: 1.1,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                Text(
                                  'Home',
                                  style: SDESFonts.display(size: 26, weight: FontWeight.w800),
                                ),
                                const SizedBox(width: 10),
                                SDESBadge(
                                  text: app.currentDate,
                                  color: SDESColors.textSecondary,
                                  fontSize: 9,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      GlassIconButton(
                        icon: Icons.notifications_outlined,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const RemindersScreen()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ConnectionCenterScreen()),
                        ),
                        child: SDESBadge(
                          text: app.syncStatus,
                          color: app.isConnected ? SDESColors.emerald : SDESColors.amber,
                          fontSize: 8.5,
                          pulsing: app.isConnected,
                        ),
                      ),
                    ],
                  ),
                ),

                // ── Scrollable Body ───────────────────────────────────
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Subtle non-blocking shield hint when core blocking permissions aren't granted yet
                        if (!perms.blockingReady) ...[
                          GlassCard(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            borderRadius: 18,
                            borderColor: SDESColors.amber.withOpacity(0.45),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
                            ),
                            child: Row(
                              children: [
                                const Icon(Icons.shield_outlined, color: SDESColors.amber, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Enable App Blocking & Overlay to activate distraction shield',
                                    style: SDESFonts.body(
                                      size: 12,
                                      weight: FontWeight.w600,
                                      color: const Color(0xFFFDE68A),
                                    ),
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: SDESColors.amber, size: 18),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                        ],

                        // ── 3-Column Glass Stats Row ──────────────────
                        Row(
                          children: [
                            Expanded(
                              child: _MiniStatCard(
                                label: 'Focus Score',
                                value: '${app.disciplineScore}%',
                                color: SDESColors.violetLight,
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
                                icon: Icons.shield_rounded,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),

                        // ── Hero Active / Next Session Card ───────────
                        if (activeBlock != null)
                          _ActiveSessionCard(block: activeBlock, focus: focus)
                        else
                          _NoActiveSession(nextBlock: nextBlock),
                        const SizedBox(height: 14),

                        // ── Quick 5-LLM AI Planner Glass Banner ───────
                        GlassCard(
                          padding: const EdgeInsets.all(15),
                          borderRadius: 20,
                          borderColor: SDESColors.cyan.withOpacity(0.35),
                          glowColor: SDESColors.cyan,
                          onTap: () => AiScheduleBridgeSheet.open(context),
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  gradient: SDESColors.violetCyanGradient,
                                ),
                                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Generate Schedule with AI',
                                      style: SDESFonts.body(size: 14, weight: FontWeight.w700),
                                    ),
                                    Text(
                                      'ChatGPT • Gemini • Grok • Claude • Kimi (Free)',
                                      style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.arrow_forward_ios_rounded,
                                  size: 14, color: SDESColors.cyanLight),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ── Today's Schedule List ─────────────────────
                        if (todayBlocks.isNotEmpty) ...[
                          Row(
                            children: [
                              Text(
                                "Today's Schedule",
                                style: SDESFonts.display(size: 17, weight: FontWeight.w700),
                              ),
                              const Spacer(),
                              Text(
                                '${todayBlocks.length} block${todayBlocks.length == 1 ? '' : 's'}',
                                style: SDESFonts.mono(size: 10, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          ...todayBlocks.map((b) => _ScheduleBlockTile(
                                block: b,
                                isActive: b == activeBlock,
                              )),
                        ] else ...[
                          GlassCard(
                            padding: const EdgeInsets.all(22),
                            child: Column(
                              children: [
                                Icon(Icons.calendar_today_outlined,
                                    size: 38, color: SDESColors.textMuted.withOpacity(0.55)),
                                const SizedBox(height: 12),
                                Text(
                                  'No schedule for today',
                                  style: SDESFonts.display(
                                    size: 17,
                                    weight: FontWeight.w700,
                                    color: SDESColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Create a block manually or build a strict whitelist plan using any free AI model.',
                                  textAlign: TextAlign.center,
                                  style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                ),
                                const SizedBox(height: 16),
                                SDESButton(
                                  label: 'CREATE SCHEDULE BLOCK',
                                  icon: Icons.add_rounded,
                                  isSmall: true,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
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

class _ActiveSessionCard extends StatelessWidget {
  final ScheduleBlock block;
  final FocusProvider focus;
  const _ActiveSessionCard({required this.block, required this.focus});

  Color _blockColor() {
    switch (block.color) {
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

  Duration _blockDuration(ScheduleBlock b) {
    try {
      final fmt = DateFormat('h:mm a');
      final s = fmt.parse(b.startTime);
      final e = fmt.parse(b.endTime);
      final diff = (e.hour * 60 + e.minute) - (s.hour * 60 + s.minute);
      return Duration(minutes: diff > 0 ? diff : diff + 24 * 60);
    } catch (_) {
      return const Duration(hours: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _blockColor();
    return GlassCard(
      borderColor: color.withOpacity(0.55),
      glowColor: color,
      padding: const EdgeInsets.all(18),
      onTap: () {
        if (focus.state != FocusState.running) {
          focus.setTask(
            block.title,
            '${block.startTime} — ${block.endTime}',
            _blockDuration(block),
            deviceMode: block.deviceMode,
          );
          focus.setBlockedApps(block.blockedApps);
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => const FocusScreen()));
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const SDESBadge(text: 'ACTIVE NOW', color: SDESColors.emerald, fontSize: 8.5, pulsing: true),
              if (block.isLaptopStrict) ...[
                const SizedBox(width: 6),
                const SDESBadge(text: 'PHONE LOCKED', color: SDESColors.crimson, fontSize: 8),
              ],
              const Spacer(),
              Text(
                '${block.startTime} – ${block.endTime}',
                style: SDESFonts.mono(size: 9.5, color: SDESColors.textMuted),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(block.title, style: SDESFonts.display(size: 22, weight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(block.category, style: SDESFonts.body(size: 12, color: color, weight: FontWeight.w600)),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.32),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.10)),
            ),
            child: Column(
              children: [
                Text(
                  focus.remainingFormatted,
                  style: SDESFonts.mono(size: 34, weight: FontWeight.w800, color: SDESColors.textPrimary),
                ),
                Text('remaining', style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SDESButton(
            label: focus.state == FocusState.running ? 'PAUSE FOCUS' : 'START FOCUS',
            icon: focus.state == FocusState.running ? Icons.pause_rounded : Icons.play_arrow_rounded,
            gradient: [color, SDESColors.cyan],
            onTap: () {
              final settings = context.read<SettingsProvider>();
              if (focus.state != FocusState.running) {
                focus.setTask(
                  block.title,
                  '${block.startTime} — ${block.endTime}',
                  _blockDuration(block),
                  deviceMode: block.deviceMode,
                );
                focus.setBlockedApps(block.blockedApps);
                focus.startFocusWith(extraApps: settings.activeBlockedPackages);
              } else {
                focus.pauseFocus();
              }
              Navigator.push(context, MaterialPageRoute(builder: (_) => const FocusScreen()));
            },
          ),
        ],
      ),
    );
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
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  String? _countdownText() {
    final b = widget.nextBlock;
    if (b == null) return null;
    try {
      final now = DateTime.now();
      final s = DateFormat('h:mm a').parse(b.startTime);
      final start = DateTime(now.year, now.month, now.day, s.hour, s.minute);
      final diff = start.difference(now);
      if (diff.isNegative || diff.inSeconds <= 0) return 'starting now…';
      final h = diff.inHours;
      final m = diff.inMinutes.remainder(60);
      final sec = diff.inSeconds.remainder(60);
      if (h > 0) return 'in ${h}h ${m}m';
      if (m > 0) return 'in ${m.toString().padLeft(2, '0')}m ${sec.toString().padLeft(2, '0')}s';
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
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: SDESColors.violet.withOpacity(0.18),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: SDESColors.violet.withOpacity(0.35)),
            ),
            child: const Icon(Icons.timer_outlined, color: SDESColors.violetLight, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('No active session', style: SDESFonts.display(size: 16, weight: FontWeight.w700)),
                if (b != null) ...[
                  Text(
                    'Next: ${b.title} at ${b.startTime}',
                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                  ),
                  if (countdown != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Starts $countdown',
                      style: SDESFonts.mono(size: 12, weight: FontWeight.w700, color: SDESColors.cyanLight),
                    ),
                  ],
                ] else
                  Text(
                    'Tap "Generate with AI" or + to build today\'s schedule',
                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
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
  const _ScheduleBlockTile({required this.block, required this.isActive});

  Color _blockColor() {
    switch (block.color) {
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

  @override
  Widget build(BuildContext context) {
    final color = _blockColor();
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: 18,
      borderColor: isActive ? color.withOpacity(0.6) : SDESColors.glassRim,
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ScheduleDetailScreen(block: block)),
      ),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 44,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [BoxShadow(color: color.withOpacity(0.55), blurRadius: 8)],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  block.title,
                  style: SDESFonts.body(size: 14, weight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      '${block.startTime} – ${block.endTime}',
                      style: SDESFonts.mono(size: 10, color: SDESColors.textMuted),
                    ),
                    SDESBadge(text: block.category, color: color, fontSize: 8),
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
          if (isActive)
            const SDESBadge(text: 'ACTIVE', color: SDESColors.emerald, fontSize: 8, pulsing: true),
        ],
      ),
    );
  }
}

class _MiniStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  final IconData icon;
  const _MiniStatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(13),
      borderRadius: 18,
      borderColor: color.withOpacity(0.28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(height: 8),
          Text(value, style: SDESFonts.display(size: 21, weight: FontWeight.w800, color: color)),
          Text(label, style: SDESFonts.body(size: 10, color: SDESColors.textMuted)),
        ],
      ),
    );
  }
}
