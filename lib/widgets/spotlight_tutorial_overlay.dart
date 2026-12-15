import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/tutorial_provider.dart';
import '../theme/sdes_theme.dart';
import '../tutorials/mobile_tutorials.dart';

class SpotlightTutorialOverlay extends StatefulWidget {
  const SpotlightTutorialOverlay({super.key});

  @override
  State<SpotlightTutorialOverlay> createState() => _SpotlightTutorialOverlayState();
}

class _SpotlightTutorialOverlayState extends State<SpotlightTutorialOverlay> {
  Rect? _targetRect;
  String? _measuredStepId;

  void _scheduleMeasure(TutorialProvider tutorial) {
    final step = tutorial.activeStep;
    if (step == null) {
      if (_targetRect != null) {
        setState(() {
          _targetRect = null;
          _measuredStepId = null;
        });
      }
      return;
    }

    if (_measuredStepId == step.id && _targetRect != null) return;
    _measuredStepId = step.id;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await _locateAndScroll(tutorial, step);
    });
  }

  Future<void> _locateAndScroll(TutorialProvider tutorial, MobileTutorialStep step) async {
    if (step.targetId == null) {
      if (mounted) setState(() => _targetRect = null);
      return;
    }

    final key = tutorial.keyFor(step.targetId!);
    BuildContext? ctx = key.currentContext;
    if (ctx == null) {
      await Future.delayed(const Duration(milliseconds: 140));
      if (!mounted) return;
      ctx = key.currentContext;
    }

    if (ctx != null && ctx.mounted) {
      final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      try {
        await Scrollable.ensureVisible(
          ctx,
          duration: reduced ? Duration.zero : const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          alignment: 0.42,
        );
      } catch (_) {}
      await Future.delayed(const Duration(milliseconds: 60));
    }

    if (!mounted) return;
    final currentCtx = key.currentContext;
    final box = currentCtx?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) {
      setState(() => _targetRect = null);
      return;
    }

    final topLeft = box.localToGlobal(Offset.zero);
    final size = box.size;
    final screen = MediaQuery.sizeOf(context);
    final pad = step.padding;
    final rect = Rect.fromLTRB(
      (topLeft.dx - pad).clamp(4.0, screen.width - 16),
      (topLeft.dy - pad).clamp(4.0, screen.height - 16),
      (topLeft.dx + size.width + pad).clamp(16.0, screen.width - 4),
      (topLeft.dy + size.height + pad).clamp(16.0, screen.height - 4),
    );
    setState(() => _targetRect = rect);
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<TutorialProvider>(
      builder: (context, tutorial, _) {
        final flow = tutorial.activeFlow;
        final step = tutorial.activeStep;
        final contextual = tutorial.contextualPrompt;
        final reduced = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

        if (flow != null && step != null) {
          _scheduleMeasure(tutorial);
          return _buildSpotlight(context, tutorial, flow, step, reduced);
        }

        _measuredStepId = null;
        if (contextual != null) {
          return _buildContextualBanner(context, tutorial, contextual, reduced);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildContextualBanner(
    BuildContext context,
    TutorialProvider tutorial,
    MobileContextualPrompt prompt,
    bool reduced,
  ) {
    final bottomPad = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 16,
      right: 16,
      bottom: bottomPad + 92,
      child: AnimatedOpacity(
        duration: reduced ? Duration.zero : const Duration(milliseconds: 200),
        opacity: 1,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF2563EB).withOpacity(0.22), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0B1220).withOpacity(0.16),
                  blurRadius: 26,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.explore_rounded, color: Color(0xFF2563EB), size: 19),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        prompt.title,
                        style: SDESFonts.display(size: 15, weight: FontWeight.w800),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        prompt.summary,
                        style: SDESFonts.body(size: 12, color: SDESColors.textSecondary, height: 1.35),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          GestureDetector(
                            onTap: () => tutorial.dismissContextualPrompt(startSuggestedTour: true),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFF2563EB),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Start Tour',
                                style: SDESFonts.body(size: 12, weight: FontWeight.w700, color: Colors.white),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: () => tutorial.dismissContextualPrompt(startSuggestedTour: false),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                'Got it',
                                style: SDESFonts.body(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: SDESColors.textSecondary,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => tutorial.dismissContextualPrompt(startSuggestedTour: false),
                  child: const Icon(Icons.close_rounded, size: 18, color: SDESColors.textMuted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSpotlight(
    BuildContext context,
    TutorialProvider tutorial,
    MobileTutorialFlow flow,
    MobileTutorialStep step,
    bool reduced,
  ) {
    final screen = MediaQuery.sizeOf(context);
    final safe = MediaQuery.paddingOf(context);
    final rect = _targetRect;
    final totalSteps = flow.steps.length;
    final stepNum = tutorial.stepIndex + 1;
    final isLast = stepNum >= totalSteps;
    final accent = flow.accentColor;

    final bool placeAbove = rect != null && rect.center.dy > screen.height * 0.54;
    final double? cardTop = placeAbove
        ? math.max(safe.top + 12, rect.top - 242)
        : (rect != null ? math.min(rect.bottom + 14, screen.height - safe.bottom - 246) : null);
    final double arrowX = rect != null ? (rect.center.dx - 16).clamp(24.0, screen.width - 56.0) : 0;

    return Positioned.fill(
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        label: 'Guided tutorial step $stepNum of $totalSteps: ${step.title}',
        child: Stack(
          children: [
            // Dimmed overlay carved cleanly around spotlight target
            Positioned.fill(
              child: IgnorePointer(
                child: TweenAnimationBuilder<Rect?>(
                  duration: reduced ? Duration.zero : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  tween: RectTween(begin: rect, end: rect),
                  builder: (_, animRect, __) {
                    return CustomPaint(
                      painter: _SpotlightHolePainter(
                        hole: animRect,
                        accent: const Color(0xFF60A5FA),
                      ),
                    );
                  },
                ),
              ),
            ),

            // Hit blockers around hole; inside hole stays clickable only when allowTargetInteraction is true
            if (rect != null) ...[
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: math.max(0, rect.top),
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
              ),
              Positioned(
                top: rect.bottom,
                left: 0,
                right: 0,
                bottom: 0,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
              ),
              Positioned(
                top: rect.top,
                left: 0,
                width: math.max(0, rect.left),
                height: rect.height,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
              ),
              Positioned(
                top: rect.top,
                left: rect.right,
                right: 0,
                height: rect.height,
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
              ),
              if (!step.allowTargetInteraction)
                Positioned.fromRect(
                  rect: rect,
                  child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
                ),
            ] else
              Positioned.fill(
                child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () {}),
              ),

            // Floating crisp white card with directional caret pointing toward spotlight
            Positioned(
              left: 16,
              right: 16,
              top: cardTop,
              bottom: rect == null ? safe.bottom + 20 : null,
              child: AnimatedSwitcher(
                duration: reduced ? Duration.zero : const Duration(milliseconds: 180),
                child: Material(
                  key: ValueKey(step.id),
                  color: Colors.transparent,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!placeAbove && rect != null)
                        Padding(
                          padding: EdgeInsets.only(left: arrowX),
                          child: const CustomPaint(
                            size: Size(16, 8),
                            painter: _ArrowTrianglePainter(pointUp: true),
                          ),
                        ),
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF020617).withOpacity(0.32),
                              blurRadius: 34,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  '$stepNum of $totalSteps',
                                  style: SDESFonts.body(
                                    size: 13,
                                    weight: FontWeight.w600,
                                    color: SDESColors.textMuted,
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: tutorial.skipTour,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    child: Text(
                                      'Skip',
                                      style: SDESFonts.body(
                                        size: 13,
                                        weight: FontWeight.w600,
                                        color: SDESColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: stepNum / totalSteps,
                                minHeight: 5,
                                backgroundColor: const Color(0xFFE2E8F0),
                                valueColor: AlwaysStoppedAnimation<Color>(accent),
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              step.title,
                              style: SDESFonts.display(
                                size: 20,
                                weight: FontWeight.w800,
                                color: const Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              step.description,
                              style: SDESFonts.body(
                                size: 13.5,
                                color: const Color(0xFF475569),
                                height: 1.45,
                              ),
                            ),
                            if (step.interactiveHint != null) ...[
                              const SizedBox(height: 11),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  children: [
                                    Icon(Icons.touch_app_rounded, size: 14, color: accent),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        step.interactiveHint!,
                                        style: SDESFonts.body(
                                          size: 12,
                                          weight: FontWeight.w700,
                                          color: const Color(0xFF1D4ED8),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                GestureDetector(
                                  onTap: tutorial.stepIndex == 0 ? null : tutorial.prevStep,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: tutorial.stepIndex == 0
                                          ? const Color(0xFFF8FAFC)
                                          : const Color(0xFFEEF2F6),
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: Text(
                                      'Back',
                                      style: SDESFonts.body(
                                        size: 13.5,
                                        weight: FontWeight.w700,
                                        color: tutorial.stepIndex == 0
                                            ? const Color(0xFFCBD5E1)
                                            : const Color(0xFF334155),
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                GestureDetector(
                                  onTap: isLast ? tutorial.finishTour : tutorial.nextStep,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: accent,
                                      borderRadius: BorderRadius.circular(11),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accent.withOpacity(0.32),
                                          blurRadius: 14,
                                          offset: const Offset(0, 5),
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      isLast ? 'Finish ✓' : 'Next →',
                                      style: SDESFonts.body(
                                        size: 13.5,
                                        weight: FontWeight.w700,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (placeAbove)
                        Padding(
                          padding: EdgeInsets.only(left: arrowX),
                          child: const CustomPaint(
                            size: Size(16, 8),
                            painter: _ArrowTrianglePainter(pointUp: false),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ArrowTrianglePainter extends CustomPainter {
  final bool pointUp;
  const _ArrowTrianglePainter({required this.pointUp});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Colors.white;
    final path = Path();
    if (pointUp) {
      path.moveTo(0, size.height);
      path.lineTo(size.width / 2, 0);
      path.lineTo(size.width, size.height);
    } else {
      path.moveTo(0, 0);
      path.lineTo(size.width / 2, size.height);
      path.lineTo(size.width, 0);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _ArrowTrianglePainter oldDelegate) => oldDelegate.pointUp != pointUp;
}

class _SpotlightHolePainter extends CustomPainter {
  final Rect? hole;
  final Color accent;

  const _SpotlightHolePainter({required this.hole, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final scrimPaint = Paint()..color = const Color(0xB8050A18);

    if (hole == null) {
      canvas.drawPath(full, scrimPaint);
      return;
    }

    final rrect = RRect.fromRectAndRadius(hole!, const Radius.circular(18));
    final holePath = Path()..addRRect(rrect);
    final cut = Path.combine(PathOperation.difference, full, holePath);
    canvas.drawPath(cut, scrimPaint);

    final ringPaint = Paint()
      ..color = accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;
    canvas.drawRRect(rrect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightHolePainter oldDelegate) {
    return oldDelegate.hole != hole || oldDelegate.accent != accent;
  }
}
