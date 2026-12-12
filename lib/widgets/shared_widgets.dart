import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/sdes_theme.dart';

/// True Liquid Glass card matching SDES Desktop:
/// BackdropFilter blur + translucent layered gradient + top specular edge sheen + curved rim.
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? borderColor;
  final double borderRadius;
  final List<Color>? gradientColors;
  final double? elevation;
  final double blurSigma;
  final Color? glowColor;
  final VoidCallback? onTap;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderColor,
    this.borderRadius = 22,
    this.gradientColors,
    this.elevation,
    this.blurSigma = 16,
    this.glowColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final rimColor = borderColor ?? SDESColors.glassRim;

    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.36),
            blurRadius: (elevation ?? 10) * 2.2,
            offset: const Offset(0, 8),
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withOpacity(0.18),
              blurRadius: 24,
              spreadRadius: -2,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors ??
                    [
                      const Color(0xFF172342).withOpacity(0.62),
                      const Color(0xFF0C1326).withOpacity(0.54),
                    ],
              ),
              border: Border.all(color: rimColor, width: 1.1),
            ),
            child: Stack(
              children: [
                // Subtle top-edge specular glass reflection
                Positioned(
                  top: 0,
                  left: 16,
                  right: 16,
                  height: 1.2,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withOpacity(0.0),
                          Colors.white.withOpacity(0.26),
                          Colors.white.withOpacity(0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: padding ?? const EdgeInsets.all(16),
                  child: child,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (onTap == null) return card;
    return _TactileGlassPress(onTap: onTap!, child: card);
  }
}

/// Tactile micro-scale wrapper for glass buttons & cards.
class _TactileGlassPress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _TactileGlassPress({required this.child, required this.onTap});

  @override
  State<_TactileGlassPress> createState() => _TactileGlassPressState();
}

class _TactileGlassPressState extends State<_TactileGlassPress> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Curved frosted glass icon button for headers and toolbars.
class GlassIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? tintColor;
  final double size;
  final double iconSize;

  const GlassIconButton({
    super.key,
    required this.icon,
    this.onTap,
    this.iconColor,
    this.tintColor,
    this.size = 40,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final tint = tintColor ?? Colors.white;
    return _TactileGlassPress(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  tint.withOpacity(tintColor != null ? 0.22 : 0.10),
                  tint.withOpacity(tintColor != null ? 0.10 : 0.04),
                ],
              ),
              border: Border.all(
                color: tintColor != null
                    ? tintColor!.withOpacity(0.42)
                    : Colors.white.withOpacity(0.15),
                width: 1,
              ),
            ),
            child: Icon(icon, size: iconSize, color: iconColor ?? SDESColors.textPrimary),
          ),
        ),
      ),
    );
  }
}

/// Frosted curved glass selectable chip.
class GlassChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final IconData? icon;
  final VoidCallback? onTap;

  const GlassChip({
    super.key,
    required this.label,
    this.selected = false,
    this.accent = SDESColors.cyanLight,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return _TactileGlassPress(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: radius,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: selected
                    ? [accent.withOpacity(0.32), accent.withOpacity(0.14)]
                    : [Colors.white.withOpacity(0.08), Colors.white.withOpacity(0.03)],
              ),
              border: Border.all(
                color: selected ? accent.withOpacity(0.75) : Colors.white.withOpacity(0.13),
                width: selected ? 1.25 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 14, color: selected ? accent : SDESColors.textMuted),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: SDESFonts.body(
                    size: 12,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? accent : SDESColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Luminous frosted glass badge.
class SDESBadge extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final bool pulsing;

  const SDESBadge({
    super.key,
    required this.text,
    this.color = SDESColors.cyanLight,
    this.fontSize = 9,
    this.pulsing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.20), color.withOpacity(0.08)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.45), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pulsing) ...[
            _PulsingDot(color: color),
            const SizedBox(width: 5),
          ],
          Text(
            text,
            style: SDESFonts.mono(
              size: fontSize,
              weight: FontWeight.w700,
              color: color,
              letterSpacing: 0.7,
            ),
          ),
        ],
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  const _PulsingDot({required this.color});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.35, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Opacity(
        opacity: _anim.value,
        child: Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: widget.color,
            boxShadow: [BoxShadow(color: widget.color.withOpacity(0.7), blurRadius: 6)],
          ),
        ),
      ),
    );
  }
}

/// Circular progress ring with soft ambient aura.
class CircularProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final String centerText;
  final String subText;
  final String labelText;
  final Color startColor;
  final Color endColor;

  const CircularProgressRing({
    super.key,
    required this.progress,
    this.size = 220,
    this.strokeWidth = 10,
    required this.centerText,
    this.subText = 'remaining',
    this.labelText = '',
    this.startColor = SDESColors.cyanLight,
    this.endColor = SDESColors.violet,
  });

  @override
  Widget build(BuildContext context) {
    final innerWidth = size * 0.64;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft glass disc behind timer
          Container(
            width: size - strokeWidth * 2.2,
            height: size - strokeWidth * 2.2,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  startColor.withOpacity(0.10),
                  const Color(0xFF0C1429).withOpacity(0.65),
                ],
              ),
              border: Border.all(color: Colors.white.withOpacity(0.08)),
            ),
          ),
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress,
              strokeWidth: strokeWidth,
              startColor: startColor,
              endColor: endColor,
            ),
          ),
          SizedBox(
            width: innerWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (labelText.isNotEmpty)
                  Text(
                    labelText,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SDESFonts.mono(
                      size: 9,
                      weight: FontWeight.w700,
                      color: SDESColors.textMuted,
                      letterSpacing: 1.2,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  centerText,
                  textAlign: TextAlign.center,
                  style: SDESFonts.mono(
                    size: 32,
                    weight: FontWeight.w800,
                    color: SDESColors.textPrimary,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subText,
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(
                    size: 11,
                    weight: FontWeight.w500,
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

class _RingPainter extends CustomPainter {
  final double progress;
  final double strokeWidth;
  final Color startColor;
  final Color endColor;

  _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = Colors.white.withOpacity(0.08);
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final rect = Rect.fromCircle(center: center, radius: radius);
    final sweep = 2 * math.pi * progress.clamp(0.001, 1.0);
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: -math.pi / 2 + sweep,
      colors: [startColor, endColor],
    );
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);

    canvas.drawArc(rect, -math.pi / 2, sweep, false, progressPaint);

    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 6
      ..color = startColor.withOpacity(0.18)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawArc(rect, -math.pi / 2, sweep, false, glowPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

/// Legacy status bar spacer kept as no-op for clean SafeArea layouts.
class SDESStatusBar extends StatelessWidget {
  final String? customTime;
  const SDESStatusBar({super.key, this.customTime});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

/// Floating Curved Liquid Glass Navigation Dock.
class SDESBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const SDESBottomNav({super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.calendar_month_rounded, label: 'Schedule'),
    (icon: Icons.timer_rounded, label: 'Focus'),
    (icon: Icons.shield_rounded, label: 'Apps'),
    (icon: Icons.grid_view_rounded, label: 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, math.max(12, bottomPad + 6)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.50),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
            BoxShadow(
              color: SDESColors.cyan.withOpacity(0.08),
              blurRadius: 20,
              spreadRadius: -2,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFF162240).withOpacity(0.76),
                    const Color(0xFF0A1022).withOpacity(0.84),
                  ],
                ),
                border: Border.all(color: Colors.white.withOpacity(0.16), width: 1.1),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: List.generate(_items.length, (i) {
                  final item = _items[i];
                  final isActive = i == currentIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: isActive
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    SDESColors.cyan.withOpacity(0.28),
                                    SDESColors.violet.withOpacity(0.24),
                                  ],
                                )
                              : null,
                          border: isActive
                              ? Border.all(color: SDESColors.cyanLight.withOpacity(0.45), width: 1)
                              : null,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.icon,
                              size: 21,
                              color: isActive ? SDESColors.cyanLight : SDESColors.textMuted,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.label,
                              style: SDESFonts.mono(
                                size: 9,
                                weight: isActive ? FontWeight.w700 : FontWeight.w500,
                                color: isActive ? SDESColors.textPrimary : SDESColors.textMuted,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// True Soft-Aurora Cosmic Background (radial gradients — zero harsh circles).
class CosmicBackground extends StatelessWidget {
  final Widget child;
  final Color? primaryGlowColor;
  final Color? secondaryGlowColor;

  const CosmicBackground({
    super.key,
    required this.child,
    this.primaryGlowColor,
    this.secondaryGlowColor,
  });

  @override
  Widget build(BuildContext context) {
    final p = primaryGlowColor ?? SDESColors.violet;
    final s = secondaryGlowColor ?? SDESColors.cyan;

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(gradient: SDESColors.bgGradient),
        ),
        Positioned(
          top: -110,
          left: -100,
          child: IgnorePointer(
            child: Container(
              width: 380,
              height: 380,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    p.withOpacity(0.22),
                    p.withOpacity(0.06),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -120,
          right: -100,
          child: IgnorePointer(
            child: Container(
              width: 360,
              height: 360,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    s.withOpacity(0.18),
                    s.withOpacity(0.05),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 220,
          right: -120,
          child: IgnorePointer(
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF6366F1).withOpacity(0.10),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Enforcement level chip.
class EnforcementChip extends StatelessWidget {
  final String level;
  const EnforcementChip({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (level.toLowerCase()) {
      case 'strict':
        color = SDESColors.violetLight;
        break;
      case 'hardcore':
        color = SDESColors.crimson;
        break;
      case 'soft':
        color = SDESColors.emerald;
        break;
      default:
        color = SDESColors.cyanLight;
    }
    return SDESBadge(text: level.toUpperCase(), color: color, fontSize: 9);
  }
}

/// Curved Polished Liquid Glass Button (primary luminous glass or frosted outline glass).
class SDESButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final IconData? icon;
  final bool isOutlined;
  final bool isSmall;
  final double borderRadius;

  const SDESButton({
    super.key,
    required this.label,
    this.onTap,
    this.gradient,
    this.icon,
    this.isOutlined = false,
    this.isSmall = false,
    this.borderRadius = 18,
  });

  @override
  Widget build(BuildContext context) {
    final height = isSmall ? 40.0 : 52.0;
    final fontSize = isSmall ? 12.0 : 14.0;
    final radius = BorderRadius.circular(borderRadius);
    final colors = gradient ?? [SDESColors.violet, SDESColors.cyan];
    final enabled = onTap != null;

    return _TactileGlassPress(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.45,
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            boxShadow: isOutlined
                ? null
                : [
                    BoxShadow(
                      color: colors.first.withOpacity(0.32),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: isSmall ? 14 : 20),
                decoration: BoxDecoration(
                  borderRadius: radius,
                  gradient: isOutlined
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.first.withOpacity(0.16),
                            Colors.white.withOpacity(0.05),
                          ],
                        )
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            colors.first.withOpacity(0.88),
                            colors.last.withOpacity(0.82),
                          ],
                        ),
                  border: Border.all(
                    color: isOutlined
                        ? colors.first.withOpacity(0.55)
                        : Colors.white.withOpacity(0.28),
                    width: 1.15,
                  ),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Specular top bevel sheen
                    Positioned(
                      top: 0,
                      left: 16,
                      right: 16,
                      height: 1.2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withOpacity(0.0),
                              Colors.white.withOpacity(0.42),
                              Colors.white.withOpacity(0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (icon != null) ...[
                          Icon(
                            icon,
                            size: isSmall ? 15 : 18,
                            color: isOutlined ? colors.first : Colors.white,
                          ),
                          const SizedBox(width: 7),
                        ],
                        Flexible(
                          child: Text(
                            label,
                            overflow: TextOverflow.ellipsis,
                            style: SDESFonts.body(
                              size: fontSize,
                              weight: FontWeight.w700,
                              color: isOutlined ? SDESColors.textPrimary : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Toggle switch with SDES glass accent.
class SDESToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;

  const SDESToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final accent = activeColor ?? SDESColors.cyanLight;
    return Transform.scale(
      scale: 0.88,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: accent,
        activeTrackColor: accent.withOpacity(0.32),
        inactiveTrackColor: Colors.white.withOpacity(0.10),
        inactiveThumbColor: SDESColors.textMuted,
      ),
    );
  }
}
