import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/focus_provider.dart';
import '../providers/app_state.dart';
import '../providers/settings_provider.dart';
import '../providers/schedule_provider.dart';
import '../providers/system_permissions_provider.dart';
import 'app_restrictions_screen.dart';
import 'break_screen.dart';
import 'permissions_setup_screen.dart';
import 'schedule_detail_screen.dart';

/// Complete, clean Daylight Focus Timer screen with duration presets, task input,
/// live Android shield health check, enforcement selector, and blocked-app summary.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  bool _congratsShown = false;
  late final TextEditingController _taskCtrl;
  static const List<int> _presetMinutes = [15, 25, 45, 60, 90, 120];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final initialTask = context.read<FocusProvider>().currentTask;
    _taskCtrl = TextEditingController(text: initialTask);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SystemPermissionsProvider>().refresh();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _taskCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      context.read<SystemPermissionsProvider>().refresh();
    }
  }

  void _showCongratsDialog(BuildContext context, FocusProvider focus) {
    if (_congratsShown) return;
    _congratsShown = true;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Column(
          children: [
            const Icon(Icons.emoji_events_rounded, size: 48, color: SDESColors.amber),
            const SizedBox(height: 10),
            Text(
              'SESSION COMPLETE!',
              textAlign: TextAlign.center,
              style: SDESFonts.display(size: 20, weight: FontWeight.w800, color: SDESColors.violet),
            ),
          ],
        ),
        content: Text(
          'Focus session completed with strict discipline. Keep the streak alive!',
          textAlign: TextAlign.center,
          style: SDESFonts.body(size: 13.5, color: SDESColors.textSecondary),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SDESButton(
            label: 'Great Work',
            isSmall: true,
            onTap: () {
              context.read<AppStateProvider>().completedSession();
              Navigator.pop(ctx);
              focus.resetFocus();
              setState(() => _congratsShown = false);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _handleStartTap(
    BuildContext context,
    FocusProvider focus,
    ScheduleProvider schedule,
    SettingsProvider settings,
    SystemPermissionsProvider perms,
  ) async {
    final targetBlock = schedule.activeOrNextFocusBlock();
    if (focus.state != FocusState.paused && targetBlock == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No schedule yet — create a schedule first to start focus.'),
        ),
      );
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const ScheduleDetailScreen()),
      );
      return;
    }

    await perms.refresh();
    if (!context.mounted) return;

    if (!perms.blockingReady) {
      final startAnyway = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Row(
            children: [
              const Icon(Icons.shield_outlined, color: SDESColors.crimson),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Enable App Blocking First',
                  style: SDESFonts.display(size: 17, weight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: Text(
            'Turn on Usage Access and Display Over Other Apps so SDES can detect and lock blocked apps immediately (no restricted settings needed).',
            style: SDESFonts.body(size: 13, color: SDESColors.textSecondary, height: 1.45),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(
                'Timer Only',
                style: SDESFonts.body(size: 13, weight: FontWeight.w600, color: SDESColors.textMuted),
              ),
            ),
            SDESButton(
              label: 'Enable Shield',
              isSmall: true,
              onTap: () {
                Navigator.pop(ctx, false);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
                );
              },
            ),
          ],
        ),
      );
      if (startAnyway != true || !context.mounted) return;
    }

    final pkgs = settings.activeBlockedPackages;
    if (focus.state != FocusState.paused && targetBlock != null) {
      final dur = schedule.durationForBlock(targetBlock);
      focus.setTask(
        targetBlock.title,
        '${targetBlock.startTime} — ${targetBlock.endTime}',
        dur,
        deviceMode: targetBlock.deviceMode,
      );
      focus.setBlockedApps(targetBlock.blockedApps);
      schedule.defaultAllowed = settings.allowedDuringFocusPackages;
      focus.startFocusWith(
        extraApps: pkgs,
        blockAll: settings.blockAllDuringFocus || targetBlock.isLaptopStrict,
        allowedApps: schedule.allowedFor(targetBlock),
      );
    } else {
      focus.startFocusWith(
        extraApps: pkgs,
        blockAll: settings.blockAllDuringFocus,
        allowedApps: settings.allowedDuringFocusPackages,
      );
    }
  }

  String _friendlyAppName(String pkg, SettingsProvider settings) {
    for (final a in settings.blockedApps) {
      if (a.packageName == pkg && a.name.trim().isNotEmpty) return a.name;
    }
    final parts = pkg.split('.');
    if (parts.isEmpty) return pkg;
    final last = parts.last == 'android' && parts.length > 1 ? parts[parts.length - 2] : parts.last;
    return last.isEmpty ? pkg : '${last[0].toUpperCase()}${last.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer5<FocusProvider, AppStateProvider, SettingsProvider, SystemPermissionsProvider,
        ScheduleProvider>(
      builder: (context, focus, app, settings, perms, schedule, _) {
        final nextBlock = schedule.activeOrNextFocusBlock();
        if (focus.state == FocusState.ended && !_congratsShown) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showCongratsDialog(context, focus);
          });
        }
        if (focus.state == FocusState.running) {
          _congratsShown = false;
        }
        final canPop = Navigator.of(context).canPop();
        final isRunning = focus.state == FocusState.running;
        final isPaused = focus.state == FocusState.paused;
        final blockedList = focus.blockedApps.isEmpty
            ? settings.activeBlockedPackages
            : focus.blockedApps;
        final selectedMins = focus.totalDuration.inMinutes;

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: isRunning ? SDESColors.emerald : SDESColors.violet,
            secondaryGlowColor: SDESColors.cyan,
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                    child: Row(
                      children: [
                        if (canPop) ...[
                          GlassIconButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          ),
                          const SizedBox(width: 10),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Focus Timer',
                                style: SDESFonts.display(size: 24, weight: FontWeight.w900),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                focus.isDesktopSynced
                                    ? 'Synced with SDES Desktop'
                                    : (settings.isMobileOnly
                                        ? 'Mobile-Only Focus Mode'
                                        : '${focus.levelName} Enforcement'),
                                style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                              ),
                            ],
                          ),
                        ),
                        SDESBadge(
                          text: isRunning
                              ? 'SHIELD ON'
                              : (perms.blockingReady ? 'READY' : 'SETUP SHIELD'),
                          color: isRunning
                              ? SDESColors.emerald
                              : (perms.blockingReady ? SDESColors.violet : SDESColors.crimson),
                          pulsing: isRunning,
                          fontSize: 9,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Live Android Blocking Permission Alert
                          if (!perms.blockingReady) ...[
                            GlassCard(
                              padding: const EdgeInsets.all(14),
                              borderRadius: 18,
                              borderColor: SDESColors.crimson.withOpacity(0.45),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const PermissionsSetupScreen()),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: SDESColors.crimson.withOpacity(0.12),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: const Icon(Icons.gpp_maybe_rounded,
                                        color: SDESColors.crimson, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          !perms.usage
                                              ? 'Usage Access needed to detect apps'
                                              : 'Display Over Apps needed for shield',
                                          style: SDESFonts.body(
                                            size: 13,
                                            weight: FontWeight.w800,
                                            color: SDESColors.crimson,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Tap here to grant permission so SDES immediately blocks distracting apps.',
                                          style: SDESFonts.body(
                                              size: 11.5, color: SDESColors.textSecondary),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_right_rounded, color: SDESColors.crimson),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Main Timer Card
                          GlassCard(
                            padding: const EdgeInsets.fromLTRB(20, 24, 20, 22),
                            borderRadius: 28,
                            child: Column(
                              children: [
                                CircularProgressRing(
                                  progress: focus.progressPercent,
                                  size: 228,
                                  strokeWidth: 12,
                                  centerText: focus.remainingFormatted,
                                  subText: isRunning
                                      ? 'locked in'
                                      : (isPaused
                                          ? 'paused'
                                          : (nextBlock == null ? 'no schedule yet' : 'scheduled ready')),
                                  labelText: (isRunning || isPaused
                                          ? (focus.currentTask.isEmpty ? 'DEEP FOCUS' : focus.currentTask)
                                          : (nextBlock != null ? nextBlock.title : 'NO SCHEDULE'))
                                      .toUpperCase(),
                                  startColor: isRunning ? SDESColors.emeraldBright : SDESColors.violet,
                                  endColor: SDESColors.cyan,
                                ),
                                const SizedBox(height: 18),

                                if (focus.timeSlot.isNotEmpty) ...[
                                  SDESBadge(
                                    text: focus.timeSlot,
                                    color: focus.deviceMode == 'laptop_strict'
                                        ? SDESColors.crimson
                                        : SDESColors.cyan,
                                    fontSize: 10,
                                  ),
                                  const SizedBox(height: 14),
                                ],

                                // Primary Controls
                                Row(
                                  children: [
                                    Expanded(
                                      child: SDESButton(
                                        label: isRunning
                                            ? 'Pause'
                                            : (isPaused
                                                ? 'Resume Focus'
                                                : (nextBlock == null ? 'Create Schedule' : 'Start Focus')),
                                        icon: isRunning
                                            ? Icons.pause_rounded
                                            : (nextBlock == null && !isPaused
                                                ? Icons.add_circle_outline_rounded
                                                : Icons.play_arrow_rounded),
                                        gradient: isRunning
                                            ? const [SDESColors.amber, SDESColors.rose]
                                            : null,
                                        onTap: () {
                                          if (isRunning) {
                                            focus.pauseFocus();
                                          } else {
                                            _handleStartTap(context, focus, schedule, settings, perms);
                                          }
                                        },
                                      ),
                                    ),
                                    if (isRunning || isPaused) ...[
                                      const SizedBox(width: 10),
                                      GlassIconButton(
                                        icon: Icons.free_breakfast_rounded,
                                        size: 54,
                                        iconSize: 22,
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
                                        iconSize: 22,
                                        iconColor: SDESColors.crimson,
                                        tintColor: SDESColors.crimson,
                                        onTap: () => focus.endFocus(),
                                      ),
                                    ],
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // Session Setup Card (Editable when idle/paused)
                          if (!isRunning) ...[
                            GlassCard(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'SESSION SETUP',
                                    style: SDESFonts.mono(
                                        size: 10,
                                        weight: FontWeight.w700,
                                        color: SDESColors.textMuted,
                                        letterSpacing: 1.2),
                                  ),
                                  const SizedBox(height: 10),
                                  TextField(
                                    controller: _taskCtrl,
                                    onChanged: (v) => focus.setQuickSession(task: v),
                                    style: SDESFonts.body(size: 14, weight: FontWeight.w600),
                                    decoration: const InputDecoration(
                                      hintText: 'What are you focusing on? (e.g. Python DSA)',
                                      prefixIcon: Icon(Icons.edit_note_rounded, size: 20),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'DURATION',
                                    style: SDESFonts.mono(
                                        size: 10,
                                        weight: FontWeight.w700,
                                        color: SDESColors.textMuted,
                                        letterSpacing: 1.2),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _presetMinutes.map((mins) {
                                      return GlassChip(
                                        label: '${mins}m',
                                        selected: selectedMins == mins,
                                        onTap: () => focus.setQuickSession(
                                          duration: Duration(minutes: mins),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                  const SizedBox(height: 14),
                                  Text(
                                    'ENFORCEMENT LEVEL',
                                    style: SDESFonts.mono(
                                        size: 10,
                                        weight: FontWeight.w700,
                                        color: SDESColors.textMuted,
                                        letterSpacing: 1.2),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: GlassChip(
                                          label: 'Normal',
                                          selected: focus.level == EnforcementLevel.normal,
                                          onTap: () => focus.setEnforcementLevel(EnforcementLevel.normal),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: GlassChip(
                                          label: 'Strict',
                                          selected: focus.level == EnforcementLevel.strict,
                                          onTap: () => focus.setEnforcementLevel(EnforcementLevel.strict),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: GlassChip(
                                          label: 'Hardcore',
                                          selected: focus.level == EnforcementLevel.hardcore,
                                          onTap: () => focus.setEnforcementLevel(EnforcementLevel.hardcore),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],

                          // Shielded Apps Card
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.shield_rounded, size: 18, color: SDESColors.crimson),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'Blocked During Focus (${blockedList.length})',
                                        style: SDESFonts.body(size: 14, weight: FontWeight.w800),
                                      ),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                            builder: (_) => const AppRestrictionsScreen()),
                                      ),
                                      child: Text(
                                        'Edit Apps',
                                        style: SDESFonts.body(
                                          size: 12.5,
                                          weight: FontWeight.w700,
                                          color: SDESColors.violet,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                if (blockedList.isEmpty)
                                  Text(
                                    'No apps selected yet. Tap "Edit Apps" to choose which apps SDES blocks.',
                                    style: SDESFonts.body(size: 12, color: SDESColors.textMuted),
                                  )
                                else
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: blockedList
                                        .take(10)
                                        .map((pkg) => SDESBadge(
                                              text: _friendlyAppName(pkg, settings),
                                              color: SDESColors.crimson,
                                              fontSize: 10,
                                            ))
                                        .toList(),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
