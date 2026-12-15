import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tutorial_provider.dart';
import '../theme/sdes_theme.dart';
import '../tutorials/mobile_tutorials.dart';
import '../widgets/shared_widgets.dart';

class TutorialHubSheet extends StatelessWidget {
  const TutorialHubSheet({super.key});

  static Future<void> open(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const TutorialHubSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TutorialProvider>(
      builder: (context, tutorial, _) {
        final pausedId = tutorial.pausedFlowId;
        MobileTutorialFlow? pausedFlow;
        if (pausedId != null) {
          for (final f in kMobileTutorialFlows) {
            if (f.id == pausedId) {
              pausedFlow = f;
              break;
            }
          }
        }

        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2E0EC),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: SDESColors.violetCyanGradient,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.explore_rounded, color: Colors.white, size: 20),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Guided Tutorials',
                              style: SDESFonts.display(size: 19, weight: FontWeight.w900),
                            ),
                            Text(
                              '${tutorial.completedFlows.length}/${kMobileTutorialFlows.length} completed • Interactive app spotlight tours',
                              style: SDESFonts.body(size: 11.5, color: SDESColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Reset tutorial progress',
                        icon: const Icon(Icons.restart_alt_rounded, color: SDESColors.textMuted),
                        onPressed: tutorial.resetAll,
                      ),
                      IconButton(
                        tooltip: 'Close',
                        icon: const Icon(Icons.close_rounded, color: SDESColors.textMuted),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFECEAF5)),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
                    children: [
                      if (pausedFlow != null)
                        GlassCard(
                          margin: const EdgeInsets.only(bottom: 14),
                          padding: const EdgeInsets.all(14),
                          borderRadius: 20,
                          borderColor: SDESColors.violet.withOpacity(0.4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'RESUME PAUSED TOUR',
                                      style: SDESFonts.mono(
                                        size: 9.5,
                                        weight: FontWeight.w800,
                                        color: SDESColors.violet,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      '${pausedFlow.title} (Step ${tutorial.pausedStepIndex + 1}/${pausedFlow.steps.length})',
                                      style: SDESFonts.display(size: 14.5, weight: FontWeight.w800),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  tutorial.resumePausedTour();
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                  decoration: BoxDecoration(
                                    color: SDESColors.ink,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    'Resume',
                                    style: SDESFonts.body(
                                      size: 12,
                                      weight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ...kMobileTutorialFlows.map((flow) {
                        final done = tutorial.completedFlows.contains(flow.id);
                        return GlassCard(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(15),
                          borderRadius: 20,
                          borderColor: done
                              ? SDESColors.emerald.withOpacity(0.4)
                              : flow.accentColor.withOpacity(0.28),
                          onTap: () {
                            Navigator.of(context).pop();
                            tutorial.startFlow(flow.id, startIndex: 0);
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: flow.accentColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(13),
                                ),
                                child: Icon(
                                  done ? Icons.check_circle_rounded : Icons.play_circle_fill_rounded,
                                  color: done ? SDESColors.emerald : flow.accentColor,
                                  size: 22,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        SDESBadge(
                                          text: '${flow.category} • ${flow.steps.length} STEPS',
                                          color: flow.accentColor,
                                          fontSize: 8.5,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          flow.estimatedTime,
                                          style: SDESFonts.body(size: 10.5, color: SDESColors.textMuted),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      flow.title,
                                      style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      flow.subtitle,
                                      style: SDESFonts.body(
                                        size: 11.5,
                                        color: SDESColors.textSecondary,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.chevron_right_rounded, color: SDESColors.textMuted),
                            ],
                          ),
                        );
                      }),
                    ],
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
