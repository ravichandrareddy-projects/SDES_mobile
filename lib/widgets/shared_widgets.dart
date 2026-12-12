import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/sdes_theme.dart';

/// Clean elevated Daylight Focus card (pure white surface, soft shadow, hairline border).
/// Replaces heavy translucent dark glass boxes with crisp, readable, live surfaces.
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
    this.blurSigma = 0,
    this.glowColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final rimColor = borderColor ?? SDESColors.cardBorder;
    final hasCustomLightTint = gradientColors != null && gradientColors!.length >= 2;

    final card = Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: radius,
        color: hasCustomLightTint ? null : Colors.white,
        gradient: hasCustomLightTint
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: gradientColors!,
              )
            : null,
        border: Border.all(color: rimColor, width: 1.1),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withOpacity(0.06),
            blurRadius: (elevation ?? 10) * 1.8,
            offset: const Offset(0, 6),
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withOpacity(0.14),
              blurRadius: 20,
              spreadRadius: -2,
              offset: const Offset(0, 6),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );

    if (onTap == null) return card;
    return _TactilePress(onTap: onTap!, child: card);
  }
}

/// Tactile micro-scale wrapper for buttons & interactive cards.
class _TactilePress extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  const _TactilePress({required this.child, required this.onTap});

  @override
  State<_TactilePress> createState() => _TactilePressState();
}

class _TactilePressState extends State<_TactilePress> {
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

/// Clean circular/squircle elevated icon button for headers and toolbars.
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
    this.size = 42,
    this.iconSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final bg = tintColor != null ? tintColor!.withOpacity(0.12) : Colors.white;
    final border = tintColor != null ? tintColor!.withOpacity(0.32) : SDESColors.cardBorder;
    return _TactilePress(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          borderRadius: radius,
          color: bg,
          border: Border.all(color: border, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(
          icon,
          size: iconSize,
          color: iconColor ?? (tintColor ?? SDESColors.textPrimary),
        ),
      ),
    );
  }
}

/// Crisp selectable pill chip.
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
    this.accent = SDESColors.ink,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(999);
    return _TactilePress(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: radius,
          color: selected ? SDESColors.ink : Colors.white,
          border: Border.all(
            color: selected ? SDESColors.ink : SDESColors.cardBorder,
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(selected ? 0.14 : 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: selected ? Colors.white : SDESColors.textMuted),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: SDESFonts.body(
                  size: 12,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : SDESColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Crisp status pill badge with soft tinted background and high-contrast ink.
class SDESBadge extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final bool pulsing;

  const SDESBadge({
    super.key,
    required this.text,
    this.color = SDESColors.cyan,
    this.fontSize = 9.5,
    this.pulsing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.28), width: 1),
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
              letterSpacing: 0.5,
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
          ),
        ),
      ),
    );
  }
}

/// Clean circular progress ring on crisp white disc.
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
    this.size = 216,
    this.strokeWidth = 12,
    required this.centerText,
    this.subText = 'remaining',
    this.labelText = '',
    this.startColor = SDESColors.emeraldBright,
    this.endColor = SDESColors.cyan,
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
          Container(
            width: size - strokeWidth * 2.1,
            height: size - strokeWidth * 2.1,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withOpacity(0.06),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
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
                      letterSpacing: 1.1,
                    ),
                  ),
                const SizedBox(height: 4),
                Text(
                  centerText,
                  textAlign: TextAlign.center,
                  style: SDESFonts.display(
                    size: 32,
                    weight: FontWeight.w800,
                    color: SDESColors.textPrimary,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subText,
                  textAlign: TextAlign.center,
                  style: SDESFonts.body(
                    size: 11.5,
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
      ..color = const Color(0xFFE2E8F0);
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

/// Crisp floating white 4-tab Daylight Focus navigation dock.
class SDESBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const SDESBottomNav({super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    (icon: Icons.wb_sunny_rounded, label: 'Today'),
    (icon: Icons.calendar_month_rounded, label: 'Schedule'),
    (icon: Icons.shield_rounded, label: 'Shield'),
    (icon: Icons.sync_rounded, label: 'Sync'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(18, 0, 18, math.max(12, bottomPad + 6)),
      child: Container(
        height: 68,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: SDESColors.cardBorder, width: 1),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F172A).withOpacity(0.10),
              blurRadius: 26,
              offset: const Offset(0, 10),
            ),
          ],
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
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    color: isActive ? SDESColors.ink : Colors.transparent,
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        item.icon,
                        size: 20,
                        color: isActive ? Colors.white : SDESColors.textMuted,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        style: SDESFonts.body(
                          size: 10.5,
                          weight: isActive ? FontWeight.w700 : FontWeight.w600,
                          color: isActive ? Colors.white : SDESColors.textMuted,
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
    );
  }
}

/// Airy, luminous Daylight Focus canvas with soft pastel sky aura.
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
    final p = primaryGlowColor ?? const Color(0xFF7C3AED);
    final s = secondaryGlowColor ?? const Color(0xFF10B981);

    return Stack(
      fit: StackFit.expand,
      children: [
        const DecoratedBox(
          decoration: BoxDecoration(gradient: SDESColors.bgGradient),
        ),
        Positioned(
          top: -120,
          left: -90,
          child: IgnorePointer(
            child: Container(
              width: 340,
              height: 340,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    p.withOpacity(0.16),
                    p.withOpacity(0.04),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.5, 1.0],
                ),
              ),
            ),
          ),
        ),
        Positioned(
          bottom: -110,
          right: -90,
          child: IgnorePointer(
            child: Container(
              width: 320,
              height: 320,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    s.withOpacity(0.12),
                    s.withOpacity(0.03),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.5, 1.0],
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
        color = SDESColors.violet;
        break;
      case 'hardcore':
        color = SDESColors.crimson;
        break;
      case 'soft':
        color = SDESColors.emerald;
        break;
      default:
        color = SDESColors.cyan;
    }
    return SDESBadge(text: level.toUpperCase(), color: color, fontSize: 9);
  }
}

/// Clean Pill CTA Button (crisp solid dark ink or vibrant gradient, or white outlined pill).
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
    this.borderRadius = 999,
  });

  @override
  Widget build(BuildContext context) {
    final height = isSmall ? 42.0 : 54.0;
    final fontSize = isSmall ? 12.5 : 15.0;
    final radius = BorderRadius.circular(borderRadius);
    final enabled = onTap != null;
    final hasCustomGradient = gradient != null && gradient!.length >= 2;
    final accentColor = hasCustomGradient ? gradient!.first : SDESColors.ink;

    return _TactilePress(
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1.0 : 0.42,
        child: Container(
          height: height,
          padding: EdgeInsets.symmetric(horizontal: isSmall ? 16 : 22),
          decoration: BoxDecoration(
            borderRadius: radius,
            color: isOutlined
                ? Colors.white
                : (hasCustomGradient ? null : SDESColors.ink),
            gradient: !isOutlined && hasCustomGradient
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: gradient!,
                  )
                : null,
            border: Border.all(
              color: isOutlined ? const Color(0xFFCBD5E1) : Colors.transparent,
              width: 1.2,
            ),
            boxShadow: isOutlined
                ? [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withOpacity(0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ]
                : [
                    BoxShadow(
                      color: accentColor.withOpacity(0.24),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: isSmall ? 16 : 19,
                  color: isOutlined ? SDESColors.textPrimary : Colors.white,
                ),
                const SizedBox(width: 8),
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
        ),
      ),
    );
  }
}

/// Clean daylight toggle switch.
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
    final accent = activeColor ?? SDESColors.emerald;
    return Transform.scale(
      scale: 0.9,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeThumbColor: Colors.white,
        activeTrackColor: accent,
        inactiveTrackColor: const Color(0xFFCBD5E1),
        inactiveThumbColor: Colors.white,
      ),
    );
  }
}
