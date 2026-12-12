import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/focus_provider.dart';
import '../providers/app_state.dart';
import '../providers/settings_provider.dart';
import 'break_screen.dart';

class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> {
  bool _congratsShown = false;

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
              style: SDESFonts.display(size: 20, weight: FontWeight.w800, color: SDESColors.cyanLight),
            ),
          ],
        ),
        content: Text(
          'Focus session completed with discipline. Keep the streak alive!',
          textAlign: TextAlign.center,
          style: SDESFonts.body(size: 13, color: SDESColors.textSecondary),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SDESButton(
            label: 'GREAT WORK!',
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

  String _friendlyAppName(String pkg) {
    final parts = pkg.split('.');
    if (parts.isEmpty) return pkg;
    final last = parts.last == 'android' && parts.length > 1 ? parts[parts.length - 2] : parts.last;
    return last.isEmpty ? pkg : '${last[0].toUpperCase()}${last.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<FocusProvider, AppStateProvider, SettingsProvider>(
      builder: (context, focus, app, settings, _) {
        if (focus.state == FocusState.ended && !_congratsShown) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _showCongratsDialog(context, focus);
          });
        }
        if (focus.state == FocusState.running) {
          _congratsShown = false;
        }
        final canPop = Navigator.of(context).canPop();

        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: focus.state == FocusState.running ? SDESColors.cyan : SDESColors.violet,
            secondaryGlowColor: SDESColors.violet,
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
                        if (canPop)
                          GlassIconButton(
                            icon: Icons.arrow_back_ios_new_rounded,
                            onTap: () => Navigator.of(context).maybePop(),
                          )
                        else
                          const SizedBox(width: 40),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Focus Mode',
                                  style: SDESFonts.display(size: 19, weight: FontWeight.w800)),
                              const SizedBox(height: 3),
                              SDESBadge(
                                text: focus.isDesktopSynced
                                    ? 'SYNCED WITH DESKTOP'
                                    : '${focus.levelName} ENFORCEMENT',
                                color: focus.isDesktopSynced ? SDESColors.cyanLight : SDESColors.emerald,
                                fontSize: 8.5,
                                pulsing: focus.state == FocusState.running,
                              ),
                            ],
                          ),
                        ),
                        GlassIconButton(
                          icon: focus.state == FocusState.running
                              ? Icons.lock_rounded
                              : Icons.lock_open_rounded,
                          iconColor: focus.state == FocusState.running
                              ? SDESColors.emerald
                              : SDESColors.violetLight,
                          tintColor: focus.state == FocusState.running
                              ? SDESColors.emerald
                              : SDESColors.violet,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: CircularProgressRing(
                              progress: focus.progressPercent,
                              size: 244,
                              strokeWidth: 12,
                              centerText: focus.remainingFormatted,
                              subText: focus.state == FocusState.running ? 'locked in' : 'ready',
                              labelText: (focus.currentTask.isEmpty
                                      ? 'DEEP FOCUS'
                                      : focus.currentTask)
                                  .toUpperCase(),
                              startColor: SDESColors.cyanLight,
                              endColor: SDESColors.violet,
                            ),
                          ),
                          const SizedBox(height: 16),

                          if (focus.timeSlot.isNotEmpty) ...[
                            Center(
                              child: SDESBadge(
                                text: focus.timeSlot,
                                color: focus.deviceMode == 'laptop_strict'
                                    ? SDESColors.crimson
                                    : SDESColors.cyanLight,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 18),
                          ],

                          // Curved Glass Controls
                          Row(
                            children: [
                              Expanded(
                                child: SDESButton(
                                  label: focus.state == FocusState.running ? 'PAUSE' : 'START FOCUS',
                                  icon: focus.state == FocusState.running
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  gradient: focus.state == FocusState.running
                                      ? const [SDESColors.amber, SDESColors.rose]
                                      : const [SDESColors.violet, SDESColors.cyan],
                                  onTap: () {
                                    if (focus.state == FocusState.running) {
                                      focus.pauseFocus();
                                    } else {
                                      focus.startFocusWith(extraApps: settings.activeBlockedPackages);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              GlassIconButton(
                                icon: Icons.free_breakfast_rounded,
                                size: 52,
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
                                size: 52,
                                iconSize: 22,
                                iconColor: SDESColors.crimson,
                                tintColor: SDESColors.crimson,
                                onTap: () => focus.endFocus(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // Blocked Apps Glass Card
                          GlassCard(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.shield_rounded, size: 16, color: SDESColors.crimson),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Blocked Apps (${focus.blockedApps.isEmpty ? settings.activeBlockedPackages.length : focus.blockedApps.length})',
                                      style: SDESFonts.body(size: 13, weight: FontWeight.w700),
                                    ),
                                    const Spacer(),
                                    SDESBadge(
                                      text: focus.state == FocusState.running ? 'SHIELD ON' : 'ARMED',
                                      color: focus.state == FocusState.running
                                          ? SDESColors.crimson
                                          : SDESColors.amber,
                                      fontSize: 8,
                                      pulsing: focus.state == FocusState.running,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: (focus.blockedApps.isEmpty
                                          ? settings.activeBlockedPackages
                                          : focus.blockedApps)
                                      .take(8)
                                      .map((pkg) => GlassChip(
                                            label: _friendlyAppName(pkg),
                                            icon: Icons.lock_rounded,
                                            selected: true,
                                            accent: SDESColors.crimson,
                                          ))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),

                          // Stats Row
                          Row(
                            children: [
                              Expanded(
                                child: GlassCard(
                                  padding: const EdgeInsets.all(15),
                                  borderColor: SDESColors.emerald.withOpacity(0.32),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.check_circle_outline_rounded,
                                          size: 18, color: SDESColors.emerald),
                                      const SizedBox(height: 8),
                                      Text('${focus.completedSessions}',
                                          style: SDESFonts.display(
                                              size: 26, color: SDESColors.emerald)),
                                      Text('Sessions Today',
                                          style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GlassCard(
                                  padding: const EdgeInsets.all(15),
                                  borderColor: SDESColors.crimson.withOpacity(0.32),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Icon(Icons.block_rounded,
                                          size: 18, color: SDESColors.crimson),
                                      const SizedBox(height: 8),
                                      Text('${focus.blockedAttempts}',
                                          style: SDESFonts.display(
                                              size: 26, color: SDESColors.crimson)),
                                      Text('Blocked Attempts',
                                          style: SDESFonts.body(size: 11, color: SDESColors.textMuted)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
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
