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
import '../providers/tutorial_provider.dart';
import '../widgets/tutorial_hub_sheet.dart';
import 'app_restrictions_screen.dart';
import 'schedule_detail_screen.dart';
import 'connection_center_screen.dart';
import 'permissions_setup_screen.dart';
import 'ai_schedule_bridge_sheet.dart';
import 'break_screen.dart';

/// Clean, unmistakable SDES Home Command Center:
/// - Signature SDES Royal Violet -> Deep Teal header with Streak & Score pills
/// - One Hero Focus & App-Blocking Card (HH:MM:SS timer + Blocked Apps pill + Duration pill + Start Blocking CTA)
/// - Clean AI Schedule Planner card + Today's Schedule list (zero clutter or competing cards)
class TodayScreen extends StatefulWidget {
  const TodayScreen({super.key});

  @override
  State<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends State<TodayScreen> {
  void _promptCreateSchedule(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('No schedule yet — create a schedule first to start blocking.'),
      ),
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
    );
  }

  Future<void> _handleBlockNow(
    BuildContext context,
    FocusProvider focus,
    ScheduleProvider schedule,
    SettingsProvider settings,
    SystemPermissionsProvider perms,
  ) async {
    final targetBlock = schedule.activeOrNextFocusBlock();
    if (focus.state != FocusState.paused && targetBlock == null) {
      _promptCreateSchedule(context);
      return;
    }

    await perms.refresh();
    if (!context.mounted) return;

    if (!perms.blockingReady) {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
      );
      if (!context.mounted) return;
      await perms.refresh();
      if (!perms.blockingReady) return;
    }

    if (focus.state != FocusState.paused && targetBlock != null) {
      final blockDur = schedule.durationForBlock(targetBlock);
      focus.setTask(
        targetBlock.title,
        '${targetBlock.startTime} — ${targetBlock.endTime}',
        blockDur,
        deviceMode: targetBlock.deviceMode,
      );
      focus.setBlockedApps(targetBlock.blockedApps);
      schedule.defaultAllowed = settings.allowedDuringFocusPackages;
      focus.startFocusWith(
        extraApps: settings.activeBlockedPackages,
        blockAll: settings.blockAllDuringFocus || targetBlock.isLaptopStrict,
        allowedApps: schedule.allowedFor(targetBlock),
      );
    } else {
      focus.startFocusWith(
        extraApps: settings.activeBlockedPackages,
        blockAll: settings.blockAllDuringFocus,
        allowedApps: settings.allowedDuringFocusPackages,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer6<AppStateProvider, FocusProvider, UserProfileProvider, ScheduleProvider,
        SettingsProvider, SystemPermissionsProvider>(
      builder: (context, app, focus, profile, schedule, settings, perms, _) {
        final isRunning = focus.state == FocusState.running;
        final isPaused = focus.state == FocusState.paused;
        final nextBlock = schedule.activeOrNextFocusBlock();
        final blockedCount = focus.blockedApps.isEmpty
            ? settings.activeBlockedPackages.length
            : focus.blockedApps.length;

        final rem = (isRunning || isPaused)
            ? focus.remaining
            : (nextBlock != null ? schedule.durationForBlock(nextBlock) : Duration.zero);
        final hh = rem.inHours.toString().padLeft(2, '0');
        final mm = rem.inMinutes.remainder(60).toString().padLeft(2, '0');
        final ss = rem.inSeconds.remainder(60).toString().padLeft(2, '0');

        final durMins = (isRunning || isPaused)
            ? focus.totalDuration.inMinutes
            : (nextBlock != null ? schedule.durationForBlock(nextBlock).inMinutes : 0);
        final durLabel = durMins <= 0
            ? 'No block'
            : (durMins >= 60
                ? (durMins % 60 == 0 ? '${durMins ~/ 60}h' : '${durMins ~/ 60}h ${durMins % 60}m')
                : '${durMins}m');

        final upcoming = schedule.blocks.where((b) => !b.isCompleted).toList();
        final now = DateTime.now();
        final dayRibbon = List.generate(5, (i) => now.subtract(Duration(days: 2 - i)));
        final tutorial = context.read<TutorialProvider>();

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ── Signature SDES Deep Royal Violet -> Teal Top Header ──
                Container(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    MediaQuery.of(context).padding.top + 14,
                    20,
                    38,
                  ),
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF3B1D8C), Color(0xFF5B21B6), Color(0xFF0D9488)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: GestureDetector(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => settings.isMobileOnly
                                        ? const PermissionsSetupScreen()
                                        : const ConnectionCenterScreen(),
                                  ),
                                ),
                                child: Container(
                                  key: tutorial.keyFor('today_mode_pill'),
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: Colors.white.withOpacity(0.24)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        settings.isMobileOnly
                                            ? Icons.smartphone_rounded
                                            : Icons.devices_rounded,
                                        color: Colors.white,
                                        size: 14,
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          settings.isMobileOnly
                                              ? 'Mobile Only'
                                              : (app.isConnected ? 'Desktop Synced' : 'Pair Laptop'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: SDESFonts.body(
                                            size: 11.5,
                                            weight: FontWeight.w700,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          _HeaderStatPill(
                            icon: Icons.local_fire_department_rounded,
                            iconColor: const Color(0xFFEA580C),
                            text: '${app.streak}d',
                          ),
                          const SizedBox(width: 6),
                          _HeaderStatPill(
                            icon: Icons.bolt_rounded,
                            iconColor: const Color(0xFF5B21B6),
                            text: '${app.disciplineScore}%',
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => TutorialHubSheet.open(context),
                            child: Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.18),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withOpacity(0.28)),
                              ),
                              child: const Tooltip(
                                message: 'Guided Tutorials',
                                child: Icon(
                                  Icons.help_outline_rounded,
                                  size: 17,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        '${app.greeting}, ${profile.name}',
                        style: SDESFonts.display(
                          size: 24,
                          weight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 14),
                      // Clean 5-day date strip
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: dayRibbon.map((d) {
                          final isToday = d.day == now.day && d.month == now.month;
                          return Container(
                            width: 58,
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: isToday ? Colors.white : Colors.white.withOpacity(0.14),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  DateFormat('E').format(d),
                                  style: SDESFonts.body(
                                    size: 11,
                                    weight: FontWeight.w600,
                                    color: isToday ? SDESColors.violet : Colors.white70,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${d.day}',
                                  style: SDESFonts.display(
                                    size: 16,
                                    weight: FontWeight.w800,
                                    color: isToday ? SDESColors.ink : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),

                // ── Hero Focus & App-Blocking Card (Overlaps Header Cleanly) ──
                Transform.translate(
                  offset: const Offset(0, -22),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: GlassCard(
                      key: tutorial.keyFor('today_timer_card'),
                      padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
                      borderRadius: 28,
                      elevation: 14,
                      child: Column(
                        children: [
                          Text(
                            isRunning
                                ? (focus.currentTask.isEmpty ? 'Focus Active' : focus.currentTask)
                                : (nextBlock != null ? nextBlock.title : 'Focus & Block Timer'),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: SDESFonts.display(size: 20, weight: FontWeight.w900),
                          ),
                          const SizedBox(height: 8),
                          SDESBadge(
                            text: isRunning
                                ? (settings.blockAllDuringFocus
                                    ? 'STRICT SHIELD ON • ALL APPS BLOCKED'
                                    : 'SHIELD ON • $blockedCount APPS LOCKED')
                                : (nextBlock == null
                                    ? 'NO SCHEDULE YET • CREATE SCHEDULE TO START'
                                    : (perms.blockingReady
                                        ? '${nextBlock.startTime} – ${nextBlock.endTime} • READY'
                                        : 'SETUP 2 PERMISSIONS TO BLOCK')),
                            color: isRunning
                                ? SDESColors.emerald
                                : (nextBlock == null
                                    ? SDESColors.textMuted
                                    : (perms.blockingReady ? SDESColors.violet : SDESColors.crimson)),
                            pulsing: isRunning,
                            fontSize: 9,
                          ),
                          const SizedBox(height: 18),

                          // Crisp HH : MM : SS Segmented Digits (responsive width)
                          Row(
                            children: [
                              Expanded(child: _TimerDigitBox(value: hh, label: 'Hours', active: isRunning)),
                              _TimerColon(active: isRunning),
                              Expanded(child: _TimerDigitBox(value: mm, label: 'Minutes', active: isRunning)),
                              _TimerColon(active: isRunning),
                              Expanded(child: _TimerDigitBox(value: ss, label: 'Seconds', active: isRunning)),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Clean 2-pill selector row: Blocked Apps + Duration
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: GestureDetector(
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const AppRestrictionsScreen(),
                                    ),
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6F5FB),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: SDESColors.cardBorder),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(Icons.shield_rounded,
                                            size: 18, color: SDESColors.crimson),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            settings.blockAllDuringFocus
                                                ? 'All apps (${settings.allowedDuringFocusPackages.length} allowed)'
                                                : '$blockedCount blocked apps',
                                            overflow: TextOverflow.ellipsis,
                                            style: SDESFonts.body(
                                              size: 13,
                                              weight: FontWeight.w700,
                                              color: SDESColors.ink,
                                            ),
                                          ),
                                        ),
                                        const Icon(Icons.chevron_right_rounded,
                                            size: 18, color: SDESColors.textMuted),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: GestureDetector(
                                  onTap: () {
                                    if (nextBlock == null) {
                                      _promptCreateSchedule(context);
                                    } else {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => ScheduleDetailScreen(block: nextBlock),
                                        ),
                                      );
                                    }
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF6F5FB),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: SDESColors.cardBorder),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.timer_outlined,
                                            size: 16, color: SDESColors.violet),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            durLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: SDESFonts.body(
                                              size: 12.5,
                                              weight: FontWeight.w800,
                                              color: SDESColors.ink,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(Icons.chevron_right_rounded,
                                            size: 16, color: SDESColors.textMuted),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Primary Full-Width Pill Button
                          if (!isRunning && !isPaused)
                            SizedBox(
                              width: double.infinity,
                              child: SDESButton(
                                label: nextBlock == null
                                    ? 'Create Schedule to Start'
                                    : (perms.blockingReady
                                        ? 'Block Now'
                                        : 'Enable Shield & Block Now'),
                                icon: nextBlock == null
                                    ? Icons.add_circle_outline_rounded
                                    : Icons.play_arrow_rounded,
                                gradient: const [Color(0xFF5B21B6), Color(0xFF0D9488)],
                                onTap: () => _handleBlockNow(context, focus, schedule, settings, perms),
                              ),
                            )
                          else
                            Row(
                              children: [
                                Expanded(
                                  child: SDESButton(
                                    label: isRunning ? 'Pause' : 'Resume',
                                    icon: isRunning
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    gradient: isRunning
                                        ? const [SDESColors.amber, SDESColors.rose]
                                        : const [Color(0xFF5B21B6), Color(0xFF0D9488)],
                                    onTap: () {
                                      if (isRunning) {
                                        focus.pauseFocus();
                                      } else {
                                        _handleBlockNow(context, focus, schedule, settings, perms);
                                      }
                                    },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                GlassIconButton(
                                  icon: Icons.free_breakfast_rounded,
                                  size: 54,
                                  iconColor: SDESColors.amber,
                                  tintColor: SDESColors.amber,
                                  onTap: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const BreakScreen()),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GlassIconButton(
                                  icon: Icons.stop_rounded,
                                  size: 54,
                                  iconColor: SDESColors.crimson,
                                  tintColor: SDESColors.crimson,
                                  onTap: () => focus.endFocus(),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ),
                ),

                // ── Clean AI Planner Action Card ──
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: GlassCard(
                    key: tutorial.keyFor('today_ai_card'),
                    padding: const EdgeInsets.all(16),
                    borderRadius: 22,
                    onTap: () {
                      tutorial.notifyAction('opened_ai_sheet');
                      AiScheduleBridgeSheet.open(context);
                    },
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: SDESColors.violetCyanGradient,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.auto_awesome_rounded,
                              color: Colors.white, size: 21),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Plan Today with AI (Free)',
                                style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                              ),
                              Text(
                                'ChatGPT • Gemini • Grok • Claude • Kimi',
                                style: SDESFonts.body(size: 11.5, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right_rounded, color: SDESColors.textMuted),
                      ],
                    ),
                  ),
                ),

                // ── Clean Today's Schedule Section ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          "Today's Sessions",
                          overflow: TextOverflow.ellipsis,
                          style: SDESFonts.display(size: 17, weight: FontWeight.w800),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
                        ),
                        child: Text(
                          '+ Add Block',
                          style: SDESFonts.body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: SDESColors.violet,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                if (upcoming.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: GlassCard(
                      padding: const EdgeInsets.all(18),
                      borderRadius: 22,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.add_rounded, size: 19, color: SDESColors.violet),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Add your first scheduled focus block',
                              overflow: TextOverflow.ellipsis,
                              style: SDESFonts.body(
                                size: 13.5,
                                weight: FontWeight.w700,
                                color: SDESColors.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Column(
                      children: upcoming.take(4).map((b) {
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(14),
                          borderRadius: 20,
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ScheduleDetailScreen(block: b)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: b.blockType == 'break'
                                      ? SDESColors.amber
                                      : SDESColors.violet,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      b.title,
                                      style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                                    ),
                                    Text(
                                      '${b.startTime} – ${b.endTime}',
                                      style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(Icons.chevron_right_rounded, color: SDESColors.textMuted),
                            ],
                          ),
                        );
                      }).toList(),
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

class _HeaderStatPill extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String text;

  const _HeaderStatPill({
    required this.icon,
    required this.iconColor,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: iconColor),
          const SizedBox(width: 4),
          Text(
            text,
            style: SDESFonts.body(size: 12.5, weight: FontWeight.w800, color: SDESColors.ink),
          ),
        ],
      ),
    );
  }
}

class _TimerDigitBox extends StatelessWidget {
  final String value;
  final String label;
  final bool active;

  const _TimerDigitBox({
    required this.value,
    required this.label,
    required this.active,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: active ? const Color(0xFFF5F3FF) : const Color(0xFFF8F7FC),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active ? SDESColors.violet.withOpacity(0.35) : SDESColors.cardBorder,
            ),
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: SDESFonts.display(
                  size: 30,
                  weight: FontWeight.w900,
                  color: active ? SDESColors.violet : SDESColors.ink,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          style: SDESFonts.body(size: 11, color: SDESColors.textMuted),
        ),
      ],
    );
  }
}

class _TimerColon extends StatelessWidget {
  final bool active;
  const _TimerColon({required this.active});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 20),
      child: Text(
        ':',
        style: SDESFonts.display(
          size: 28,
          weight: FontWeight.w900,
          color: active ? SDESColors.violet : SDESColors.textMuted,
        ),
      ),
    );
  }
}
