import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/sdes_theme.dart';
import '../widgets/shared_widgets.dart';
import '../providers/focus_provider.dart';

class BreakScreen extends StatelessWidget {
  const BreakScreen({super.key});

  static const _activities = [
    (icon: Icons.directions_walk_rounded, label: 'Walk', color: SDESColors.emerald),
    (icon: Icons.self_improvement_rounded, label: 'Stretch', color: SDESColors.cyan),
    (icon: Icons.water_drop_rounded, label: 'Water', color: SDESColors.cyan),
    (icon: Icons.restaurant_rounded, label: 'Snack', color: SDESColors.amber),
    (icon: Icons.music_note_rounded, label: 'Music', color: SDESColors.violet),
    (icon: Icons.air_rounded, label: 'Breathe', color: SDESColors.emerald),
  ];

  @override
  Widget build(BuildContext context) {
    return Consumer<FocusProvider>(
      builder: (context, focus, _) {
        return Scaffold(
          backgroundColor: SDESColors.bg,
          body: Stack(
            children: [
              // Ambient green glow for break mode
              Positioned(top: -40, left: -40, child: Container(width: 250, height: 250, decoration: BoxDecoration(shape: BoxShape.circle, color: SDESColors.emerald.withOpacity(0.07)))),
              Positioned(bottom: -60, right: -40, child: Container(width: 220, height: 220, decoration: BoxDecoration(shape: BoxShape.circle, color: SDESColors.amber.withOpacity(0.06)))),
              SafeArea(
                child: Column(
                  children: [
                    const SDESStatusBar(),
                    // Header
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              width: 36, height: 36,
                              decoration: BoxDecoration(color: SDESColors.surface, borderRadius: BorderRadius.circular(10), border: Border.all(color: SDESColors.borderSlate)),
                              child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: SDESColors.textSecondary),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SDESBadge(text: 'BREAK MODE', color: SDESColors.amber, fontSize: 9),
                              const SizedBox(height: 2),
                              const Text('Controlled Recovery', style: TextStyle(fontFamily: 'SpaceGrotesk', fontSize: 16, fontWeight: FontWeight.w700, color: SDESColors.textPrimary)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: Column(
                          children: [
                            const SizedBox(height: 16),
                            // Break timer ring (amber/emerald)
                            CircularProgressRing(
                              progress: focus.state == FocusState.break_
                                  ? focus.breakProgressPercent
                                  : 1.0,
                              size: 220,
                              strokeWidth: 10,
                              centerText: focus.state == FocusState.break_
                                  ? focus.breakRemainingFormatted
                                  : '10:00',
                              subText: 'remaining',
                              labelText: 'BREAK',
                              startColor: SDESColors.emerald,
                              endColor: SDESColors.amber,
                            ),
                            const SizedBox(height: 20),
                            // Start break button
                            if (focus.state != FocusState.break_)
                              SDESButton(
                                label: 'START BREAK',
                                icon: Icons.free_breakfast_rounded,
                                gradient: [SDESColors.emerald, SDESColors.amber.withOpacity(0.8)],
                                onTap: () => focus.startBreak(),
                              ),
                            const SizedBox(height: 20),
                            // Approved activities
                            GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.check_circle_outline_rounded, size: 16, color: SDESColors.emerald),
                                      const SizedBox(width: 8),
                                      const Text('Approved Activities', style: TextStyle(fontFamily: 'Inter', fontSize: 13, fontWeight: FontWeight.w600, color: SDESColors.textPrimary)),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: _activities.map((a) => _ActivityChip(icon: a.icon, label: a.label, color: a.color)).toList(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Control buttons
                            Row(
                              children: [
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () {}, // Extend break
                                    child: Container(
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: SDESColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: SDESColors.borderSlate),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.add_rounded, size: 16, color: SDESColors.amber),
                                          SizedBox(width: 6),
                                          Text('+5 min', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.amber, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: GestureDetector(
                                    onTap: () => Navigator.pop(context),
                                    child: Container(
                                      height: 46,
                                      decoration: BoxDecoration(
                                        color: SDESColors.surface,
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: SDESColors.crimson.withOpacity(0.4)),
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(Icons.skip_next_rounded, size: 16, color: SDESColors.crimson),
                                          SizedBox(width: 6),
                                          Text('Skip Break', style: TextStyle(fontFamily: 'Inter', fontSize: 13, color: SDESColors.crimson, fontWeight: FontWeight.w600)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Warning banner
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: SDESColors.amber.withOpacity(0.08),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: SDESColors.amber.withOpacity(0.3)),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.warning_amber_rounded, size: 16, color: SDESColors.amber),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Text(
                                      'Strict enforcement resumes automatically when break ends.',
                                      style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: SDESColors.amber),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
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
    return GestureDetector(
      onTap: () => setState(() => _selected = !_selected),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: _selected ? widget.color.withOpacity(0.2) : SDESColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: _selected ? widget.color.withOpacity(0.6) : SDESColors.borderSlate),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(widget.icon, size: 14, color: _selected ? widget.color : SDESColors.textMuted),
            const SizedBox(width: 6),
            Text(widget.label, style: TextStyle(fontFamily: 'Inter', fontSize: 12, color: _selected ? widget.color : SDESColors.textSecondary, fontWeight: _selected ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
