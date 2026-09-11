import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/sdes_theme.dart';

/// Glassmorphism card widget
class GlassCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets? padding;
  final EdgeInsets? margin;
  final Color? borderColor;
  final double borderRadius;
  final List<Color>? gradientColors;
  final double? elevation;

  const GlassCard({
    super.key,
    required this.child,
    this.padding,
    this.margin,
    this.borderColor,
    this.borderRadius = 16,
    this.gradientColors,
    this.elevation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: gradientColors ?? [
            const Color(0xFF111827).withOpacity(0.85),
            const Color(0xFF0E1322).withOpacity(0.95),
          ],
        ),
        border: Border.all(
          color: borderColor ?? SDESColors.borderSlate,
          width: 1,
        ),
        boxShadow: elevation != null
            ? [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: elevation! * 2, offset: const Offset(0, 4))]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}

/// Neon glow badge
class SDESBadge extends StatelessWidget {
  final String text;
  final Color color;
  final double fontSize;
  final bool pulsing;

  const SDESBadge({
    super.key,
    required this.text,
    this.color = SDESColors.cyan,
    this.fontSize = 9,
    this.pulsing = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.4), width: 1),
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
            style: TextStyle(
              fontFamily: 'JetBrainsMono',
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.8,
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
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200))..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.4, end: 1.0).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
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
          decoration: BoxDecoration(shape: BoxShape.circle, color: widget.color),
        ),
      ),
    );
  }
}

/// Circular progress ring (for focus timer)
class CircularProgressRing extends StatelessWidget {
  final double progress; // 0.0 to 1.0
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
    this.startColor = SDESColors.cyan,
    this.endColor = SDESColors.violet,
  });

  @override
  Widget build(BuildContext context) {
    // Fixed inner width = prevents text-width changes from ever shifting the ring
    final innerWidth = size * 0.62;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The ring painter
          CustomPaint(
            size: Size(size, size),
            painter: _RingPainter(
              progress: progress,
              strokeWidth: strokeWidth,
              startColor: startColor,
              endColor: endColor,
            ),
          ),
          // Fixed-width inner box: text never affects ring alignment
          SizedBox(
            width: innerWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (labelText.isNotEmpty)
                  Text(
                    labelText,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: SDESColors.textSecondary,
                      letterSpacing: 1.2,
                    ),
                  ),
                Text(
                  centerText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'JetBrainsMono',
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: SDESColors.textPrimary,
                    height: 1.1,
                  ),
                ),
                Text(
                  subText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: SDESColors.textSecondary,
                    letterSpacing: 1.0,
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

  _RingPainter({required this.progress, required this.strokeWidth, required this.startColor, required this.endColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;

    // Background track
    final trackPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..color = const Color(0xFF1A2133);
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    // Progress arc
    final rect = Rect.fromCircle(center: center, radius: radius);
    final gradient = SweepGradient(
      startAngle: -math.pi / 2,
      endAngle: -math.pi / 2 + 2 * math.pi * progress,
      colors: [startColor, endColor],
    );
    final progressPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..shader = gradient.createShader(rect);

    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, progressPaint);

    // Glow effect
    final glowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth + 4
      ..color = endColor.withOpacity(0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, glowPaint);
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.progress != progress;
}

/// Status bar simulation widget for Android
class SDESStatusBar extends StatelessWidget {
  final String? customTime;
  const SDESStatusBar({super.key, this.customTime});

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// Bottom nav bar for SDES
class SDESBottomNav extends StatelessWidget {
  final int currentIndex;
  final Function(int) onTap;

  const SDESBottomNav({super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    (icon: Icons.home_rounded, label: 'Home'),
    (icon: Icons.calendar_month_rounded, label: 'Schedule'),
    (icon: Icons.timer_rounded, label: 'Focus'),
    (icon: Icons.shield_rounded, label: 'Apps'),
    (icon: Icons.more_horiz_rounded, label: 'More'),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    return Container(
      padding: EdgeInsets.only(bottom: bottomPadding),
      decoration: BoxDecoration(
        color: SDESColors.bgDeep.withOpacity(0.95),
        border: const Border(top: BorderSide(color: SDESColors.borderSlate, width: 1)),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.4), blurRadius: 20, offset: const Offset(0, -4))],
      ),
      child: SizedBox(
        height: 70,
        child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(_items.length, (i) {
          final item = _items[i];
          final isActive = i == currentIndex;
          return GestureDetector(
            onTap: () => onTap(i),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              decoration: isActive
                  ? const BoxDecoration(
                      border: Border(bottom: BorderSide(color: SDESColors.cyan, width: 2)),
                    )
                  : null,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.icon, size: 22, color: isActive ? SDESColors.cyan : SDESColors.textMuted),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    style: TextStyle(
                      fontFamily: 'JetBrainsMono',
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: isActive ? SDESColors.cyan : SDESColors.textMuted,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
      ),
    );
  }
}

/// Cosmic ambient background widget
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
    return Stack(
      fit: StackFit.expand, // <-- forces background to fill parent completely
      children: [
        Container(color: SDESColors.bg),
        Positioned(
          top: -60,
          left: -80,
          child: Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (primaryGlowColor ?? SDESColors.violet).withOpacity(0.08),
            ),
          ),
        ),
        Positioned(
          bottom: -80,
          right: -60,
          child: Container(
            width: 240,
            height: 240,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: (secondaryGlowColor ?? SDESColors.cyan).withOpacity(0.06),
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Enforcement level chip
class EnforcementChip extends StatelessWidget {
  final String level;
  const EnforcementChip({super.key, required this.level});

  @override
  Widget build(BuildContext context) {
    Color color;
    switch (level.toLowerCase()) {
      case 'strict': color = SDESColors.violet; break;
      case 'hardcore': color = SDESColors.crimson; break;
      case 'soft': color = SDESColors.emerald; break;
      default: color = SDESColors.cyan;
    }
    return SDESBadge(text: level.toUpperCase(), color: color, fontSize: 9);
  }
}

/// Gradient button
class SDESButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final List<Color>? gradient;
  final IconData? icon;
  final bool isOutlined;
  final bool isSmall;

  const SDESButton({
    super.key,
    required this.label,
    this.onTap,
    this.gradient,
    this.icon,
    this.isOutlined = false,
    this.isSmall = false,
  });

  @override
  Widget build(BuildContext context) {
    final height = isSmall ? 36.0 : 48.0;
    final fontSize = isSmall ? 11.0 : 13.0;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        height: height,
        decoration: BoxDecoration(
          gradient: isOutlined ? null : LinearGradient(
            colors: gradient ?? [SDESColors.violet, SDESColors.cyan.withOpacity(0.8)],
          ),
          color: isOutlined ? Colors.transparent : null,
          borderRadius: BorderRadius.circular(12),
          border: isOutlined ? Border.all(color: SDESColors.violet, width: 1.5) : null,
          boxShadow: isOutlined ? null : [
            BoxShadow(color: SDESColors.violet.withOpacity(0.3), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: isSmall ? 14 : 16, color: Colors.white),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                color: isOutlined ? SDESColors.violet : Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Toggle switch with SDES style
class SDESToggle extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color? activeColor;

  const SDESToggle({super.key, required this.value, required this.onChanged, this.activeColor});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.85,
      child: Switch(
        value: value,
        onChanged: onChanged,
        activeColor: activeColor ?? SDESColors.cyan,
        activeTrackColor: (activeColor ?? SDESColors.cyan).withOpacity(0.3),
        inactiveTrackColor: SDESColors.borderSlate,
        inactiveThumbColor: SDESColors.textMuted,
      ),
    );
  }
}
