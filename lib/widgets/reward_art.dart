import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';

/// The launcher mark stays untouched inside a bevelled gold rim.
class SdesCoin extends StatelessWidget {
  final double size;
  const SdesCoin({super.key, this.size = 26});
  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
        child: Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(size * .105),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const SweepGradient(colors: [
          Color(0xffc57318),
          Color(0xffffed99),
          Color(0xffa45109),
          Color(0xffffc341),
          Color(0xfffff2ac),
          Color(0xffc57318),
        ]),
        boxShadow: [
          BoxShadow(color: const Color(0x55562c00), offset: Offset(0, size * .045), blurRadius: size * .04)
        ],
      ),
      child: ClipOval(
          child: ColoredBox(
              color: const Color(0xff060617),
              child: Image.asset('assets/logo.png', fit: BoxFit.cover, cacheWidth: 160))),
    ));
  }
}

class StreakFlame extends StatefulWidget {
  final double size;
  final bool active;
  final int seed;
  final bool animate;
  const StreakFlame({super.key, this.size = 23, this.active = true, this.seed = 0, this.animate = true});

  @override
  State<StreakFlame> createState() => _StreakFlameState();
}

class _StreakFlameState extends State<StreakFlame> with SingleTickerProviderStateMixin {
  late final _cycle = AnimationController(vsync: this, duration: const Duration(milliseconds: 1450));
  @override
  void dispose() {
    _cycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.select<SettingsProvider, bool>((s) => s.ambientAnimations);
    final play = motion &&
        widget.animate &&
        widget.active &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.of(context);
    if (play && !_cycle.isAnimating) _cycle.repeat();
    if (!play && _cycle.isAnimating) _cycle.stop();
    return RepaintBoundary(
        child: CustomPaint(
      size: Size.square(widget.size),
      painter: _FlamePainter(_cycle, widget.active, widget.seed),
    ));
  }
}

class _FlamePainter extends CustomPainter {
  final Animation<double> clock;
  final bool active;
  final int seed;
  _FlamePainter(this.clock, this.active, this.seed) : super(repaint: clock);

  @override
  void paint(Canvas c, Size size) {
    final u = size.shortestSide / 32;
    c.save();
    c.scale(u);
    final t = (clock.value + seed * .137) * 2 * math.pi;
    final sway = 2.5 * math.sin(2 * t) + .9 * math.sin(5 * t);
    final tip = 2.5 + 1.35 * math.cos(3 * t);
    final p = Paint();
    if (active) {
      p.shader = const RadialGradient(colors: [Color(0x77ff9200), Color(0x00ffad00)])
          .createShader(const Rect.fromLTWH(0, 1, 32, 32));
      c.drawCircle(const Offset(16, 17), 16, p);
      p.shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xffffb11a), Color(0xffff6011), Color(0xffef3218)])
          .createShader(const Rect.fromLTWH(4, 0, 24, 31));
    } else {
      p.color = const Color(0xffbcb6d0);
    }
    final outline = Path()
      ..moveTo(16, 31)
      ..cubicTo(4, 31, 1, 20, 8, 12 + sway * .5)
      ..quadraticBezierTo(8, 16, 11, 17)
      ..cubicTo(9, 11, 17 + sway, 8, 14 + sway, tip)
      ..cubicTo(21 + sway, 4, 24, 11, 22, 15)
      ..quadraticBezierTo(25, 14, 25, 10 - sway * .4)
      ..cubicTo(32, 21, 27, 31, 16, 31);
    c.drawPath(outline, p);
    p.shader = null;
    p.color = active ? const Color(0xffffdc44) : const Color(0xffeeeaf9);
    c.drawPath(
        Path()
          ..moveTo(16, 30)
          ..cubicTo(10, 30, 8, 24, 12, 19)
          ..quadraticBezierTo(12, 22, 14, 22)
          ..quadraticBezierTo(18 + sway, 17, 16 + sway, 12 + tip)
          ..cubicTo(26, 23, 22, 30, 16, 30),
        p);
    if (active) {
      p.color = const Color(0xfffff8bc);
      c.drawOval(Rect.fromCenter(center: const Offset(16, 27), width: 5, height: 6 + math.sin(3 * t)), p);
      for (int i = 0; i < 3; i++) {
        final age = (clock.value * 2 + i / 3 + seed * .17) % 1;
        p.color = Color.fromRGBO(255, 128, 14, 1 - age);
        c.drawCircle(Offset((i.isEven ? 7 : 25) + 1.3 * math.sin(t + i), 10 - 8 * age), 1.55 * (1 - age), p);
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_FlamePainter old) => old.active != active || old.seed != seed || old.clock != clock;
}
