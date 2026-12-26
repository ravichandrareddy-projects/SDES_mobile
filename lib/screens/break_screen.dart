import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/focus_provider.dart';
import '../providers/settings_provider.dart';

class BreakScreen extends StatelessWidget {
  const BreakScreen({super.key});

  static const _activities = [
    (icon: Icons.directions_walk_rounded, label: 'Walk', color: SDESColors.emerald),
    (icon: Icons.self_improvement_rounded, label: 'Stretch', color: SDESColors.cyanLight),
    (icon: Icons.water_drop_rounded, label: 'Water', color: SDESColors.cyanLight),
    (icon: Icons.restaurant_rounded, label: 'Snack', color: SDESColors.amber),
    (icon: Icons.music_note_rounded, label: 'Music', color: SDESColors.violetLight),
    (icon: Icons.air_rounded, label: 'Breathe', color: SDESColors.emerald),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer2<FocusProvider, SettingsProvider>(
      builder: (context, focus, settings, _) {
        final defaultMins = settings.breakDurationMinutes;
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: CosmicBackground(
            primaryGlowColor: SDESColors.emerald,
            secondaryGlowColor: SDESColors.amber,
            child: SafeArea(
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                    child: Row(
                      children: [
                        GlassIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () => Navigator.pop(context),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SDESBadge(text: 'BREAK MODE', color: SDESColors.amber, fontSize: 8.5),
                            const SizedBox(height: 2),
                            Text('Controlled Recovery',
                                style: SDESFonts.display(size: 18, weight: FontWeight.w800)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                      child: Column(
                        children: [
                          CircularProgressRing(
                            progress: focus.state == FocusState.break_ ? focus.breakProgressPercent : 1.0,
                            size: 224,
                            strokeWidth: 11,
                            centerText: focus.state == FocusState.break_
                                ? focus.breakRemainingFormatted
                                : '${defaultMins.toString().padLeft(2, '0')}:00',
                            subText: 'remaining',
                            labelText: 'RECOVERY',
                            startColor: SDESColors.emerald,
                            endColor: SDESColors.amber,
                          ),
                          const SizedBox(height: 22),
                          if (focus.state != FocusState.break_)
                            SDESButton(
                              label: 'START BREAK ($defaultMins MIN)',
                              icon: Icons.free_breakfast_rounded,
                              gradient: const [SDESColors.emerald, SDESColors.amber],
                              onTap: () => focus.startBreak(duration: Duration(minutes: defaultMins)),
                            ),
                          const SizedBox(height: 18),
                          GlassCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(Icons.check_circle_outline_rounded,
                                        size: 16, color: SDESColors.emerald),
                                    const SizedBox(width: 8),
                                    Text('Approved Recovery',
                                        style: SDESFonts.body(size: 13, weight: FontWeight.w700)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: _activities
                                      .map((a) => _ActivityChip(icon: a.icon, label: a.label, color: a.color))
                                      .toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                child: SDESButton(
                                  label: '+5 MIN',
                                  icon: Icons.add_rounded,
                                  isSmall: true,
                                  isOutlined: true,
                                  gradient: const [SDESColors.amber, SDESColors.amber],
                                  onTap: () => focus.extendBreak(const Duration(minutes: 5)),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: SDESButton(
                                  label: 'SKIP BREAK',
                                  icon: Icons.skip_next_rounded,
                                  isSmall: true,
                                  isOutlined: true,
                                  gradient: const [SDESColors.crimson, SDESColors.rose],
                                  onTap: () {
                                    focus.skipBreak();
                                    Navigator.pop(context);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          GlassCard(
                            padding: const EdgeInsets.all(13),
                            borderRadius: 16,
                            borderColor: SDESColors.amber.withOpacity(0.35),
                            child: Row(
                              children: [
                                const Icon(Icons.warning_amber_rounded, size: 17, color: SDESColors.amber),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Strict enforcement resumes automatically when break ends.',
                                    style: SDESFonts.body(size: 12, color: SDESColors.amber),
                                  ),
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

class _ActivityChip extends StatefulWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _ActivityChip({required this.icon, required this.label, required this.color});

  @override
  State<_ActivityChip> createState() => _ActivityChipState();
}

class _ActivityChipState extends State<_ActivityChip> {
  bool _selected = false;

  @override
  Widget build(BuildContext context) {
    return GlassChip(
      label: widget.label,
      icon: widget.icon,
      selected: _selected,
      accent: widget.color,
      onTap: () => setState(() => _selected = !_selected),
    );
  }
}
