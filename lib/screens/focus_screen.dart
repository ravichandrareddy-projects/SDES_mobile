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
        backgroundColor: SDESColors.surface,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: SDESColors.borderViolet)),
        title: Column(
          children: const [
            Text('🎉', style: TextStyle(fontSize: 48)),
            SizedBox(height: 10),
            Text(
              'CONGRATULATIONS!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: SDESColors.cyan,
              ),
            ),
          ],
        ),
        content: const Text(
          'Focus session completed successfully! Great job staying disciplined.',
          textAlign: TextAlign.center,
          style: TextStyle(color: SDESColors.textPrimary, fontSize: 14),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SDESColors.violet,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              focus.resetFocus();
              setState(() {
                _congratsShown = false;
              });
            },
            child: const Text('GREAT WORK!',
                style: TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer3<FocusProvider, AppStateProvider, SettingsProvider>(
      builder: (context, focus, app, settings, _) {
        if (focus.state == FocusState.ended && !_congratsShown) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showCongratsDialog(context, focus);
          });
        }
        if (focus.state == FocusState.running) {
          _congratsShown = false;
        }
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: SDESColors.violet,
            secondaryGlowColor: SDESColors.cyan,
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SDESStatusBar(),

                  // ── Header ──────────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 8),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).maybePop(),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: SDESColors.surface,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: SDESColors.borderSlate),
                            ),
                            child: const Icon(
                                Icons.arrow_back_ios_new_rounded,
                                size: 16,
                                color: SDESColors.textSecondary),
                          ),
                        ),
                        const Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Focus Mode',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'SpaceGrotesk',
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  color: SDESColors.textPrimary,
                                ),
                              ),
                              SizedBox(height: 2),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _PulsingDot(),
                                  SizedBox(width: 5),
                                  Text(
                                    'Strict Enforcement',
                                    style: TextStyle(
                                      fontFamily: 'JetBrainsMono',
                                      fontSize: 9,
                                      color: SDESColors.emerald,
                                      letterSpacing: 0.8,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: SDESColors.violet.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: SDESColors.borderViolet),
                          ),
                          child: const Icon(Icons.lock_rounded,
                              size: 18, color: SDESColors.violet),
                        ),
                      ],
                    ),
                  ),

                  // ── Scrollable body ──────────────────────────────────
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                      // Column stretches to the FULL width of the scroll area
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // ── Timer Ring (centered explicitly) ─────────
                          Center(
                            child: CircularProgressRing(
                              progress: focus.progressPercent,
                              size: 240,
                              strokeWidth: 12,
                              centerText: focus.remainingFormatted,
                              subText: 'remaining',
                              labelText: focus.currentTask.toUpperCase(),
                              startColor: SDESColors.cyan,
                              endColor: SDESColors.violet,
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ── Time slot badge (centered) ────────────────
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 5),
                              decoration: BoxDecoration(
                                color: SDESColors.cyan.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: SDESColors.borderCyan),
                              ),
                              child: Text(
                                focus.timeSlot,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  fontSize: 11,
                                  color: SDESColors.cyan,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // ── Enforcement badge (centered) ──────────────
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: SDESColors.surface,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: SDESColors.borderViolet),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.shield_rounded,
                                      size: 14,
                                      color: SDESColors.violet),
                                  const SizedBox(width: 6),
                                  const Text('Focus Mode',
                                      style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 12,
                                          color: SDESColors.textPrimary)),
                                  const SizedBox(width: 8),
                                  SDESBadge(
                                      text: focus.levelName,
                                      color: SDESColors.violet,
                                      fontSize: 9),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ── Control buttons (full width, no overflow) ─
                          Row(
                            children: [
                              Expanded(
                                child: _ControlButton(
                                  label: focus.state == FocusState.running
                                      ? 'PAUSE'
                                      : 'START FOCUS',
                                  color: focus.state == FocusState.running
                                      ? SDESColors.amber
                                      : SDESColors.violet,
                                  icon: focus.state == FocusState.running
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  onTap: () {
                                    if (focus.state == FocusState.running) {
                                      focus.pauseFocus();
                                    } else {
                                      // Merge globally blocked-during-focus apps:
                                      // blocking Instagram in App Restrictions
                                      // must apply even if this session's own
                                      // list is empty.
                                      final global = settings.blockedApps
                                          .where((a) =>
                                              a.isBlocked ||
                                              a.blockDuringFocus)
                                          .map((a) => a.packageName)
                                          .toList();
                                      focus.startFocusWith(
                                          extraApps: global);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              _SmallControlButton(
                                icon: Icons.free_breakfast_rounded,
                                color: SDESColors.amber,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          const BreakScreen()),
                                ),
                              ),
                              const SizedBox(width: 8),
                              _SmallControlButton(
                                icon: Icons.stop_rounded,
                                color: SDESColors.crimson,
                                onTap: () => focus.endFocus(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),

                          // ── Blocked apps (full width) ─────────────────
                          GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: const BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: SDESColors.crimson,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Text(
                                      'Blocked Apps',
                                      style: TextStyle(
                                        fontFamily: 'Inter',
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: SDESColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '(${focus.blockedApps.length})',
                                      style: const TextStyle(
                                        fontFamily: 'JetBrainsMono',
                                        fontSize: 11,
                                        color: SDESColors.textMuted,
                                      ),
                                    ),
                                    const Spacer(),
                                    SDESBadge(
                                      text: 'SHIELD ON',
                                      color: SDESColors.crimson,
                                      fontSize: 8,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: focus.blockedApps
                                      .take(6)
                                      .map((a) =>
                                          _BlockedAppChip(name: a))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),

                          // ── Session stats (full width) ────────────────
                          Row(
                            children: [
                              Expanded(
                                child: _StatCard(
                                  label: 'Sessions Today',
                                  value: '${focus.completedSessions}',
                                  icon: Icons.check_circle_outline_rounded,
                                  color: SDESColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _StatCard(
                                  label: 'Blocked Attempts',
                                  value: '${focus.blockedAttempts}',
                                  icon: Icons.block_rounded,
                                  color: SDESColors.crimson,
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

// ─────────────────────────────────────────────────────────────────────────────
// Private widgets
// ─────────────────────────────────────────────────────────────────────────────

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();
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
        vsync: this,
        duration: const Duration(milliseconds: 800))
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
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: SDESColors.emerald,
            ),
          ),
        ),
      );
}

class _ControlButton extends StatelessWidget {
  final String label;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;
  const _ControlButton({
    required this.label,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient:
              LinearGradient(colors: [color, color.withOpacity(0.7)]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
                color: color.withOpacity(0.4),
                blurRadius: 14,
                offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallControlButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _SmallControlButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: color.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Icon(icon, size: 22, color: color),
      ),
    );
  }
}

class _BlockedAppChip extends StatelessWidget {
  final String name;
  const _BlockedAppChip({required this.name});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: SDESColors.crimson.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border:
            Border.all(color: SDESColors.crimson.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.lock_rounded,
              size: 10, color: SDESColors.crimson),
          const SizedBox(width: 4),
          Text(name,
              style: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 11,
                  color: SDESColors.textSecondary)),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  const _StatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: color),
          const SizedBox(height: 8),
          Text(value,
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: color,
              )),
          Text(label,
              style: const TextStyle(
                fontFamily: 'Inter',
                fontSize: 10,
                color: SDESColors.textMuted,
              )),
        ],
      ),
    );
  }
}