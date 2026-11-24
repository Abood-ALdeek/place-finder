import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The app's backdrop, "aurora silk": a warm blush base with big soft colour
/// glows (burgundy, rose, gold, lavender) that drift slowly, two flowing silk
/// ribbons and light bubbles rising gently. It moves very slowly, so it feels
/// alive without distracting.
class AppBackground extends StatefulWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF1F3), Color(0xFFFBEFF4), Color(0xFFF6ECF6)],
          stops: [0, 0.5, 1],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: BackdropPainter(clock: still ? null : _clock)),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class BackdropPainter extends CustomPainter {
  BackdropPainter({this.clock}) : super(repaint: clock);

  /// 0..1 over a minute; null draws a still frame.
  final Animation<double>? clock;

  static const _burgundy = Color(0xFF800020);
  static const _rose = Color(0xFFE91E63);
  static const _gold = Color(0xFFE0A84A);
  static const _lavender = Color(0xFF9C6ADE);

  static final _rnd = math.Random(11);
  static final _bubbles = List.generate(
    16,
    (_) => (_rnd.nextDouble(), _rnd.nextDouble(), 6 + _rnd.nextDouble() * 22, _rnd.nextDouble()),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final t = (clock?.value ?? 0.15) * 2 * math.pi;

    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color,
              color.withValues(alpha: color.a * 0.4),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.45, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Drifting colour glows (each on its own slow loop).
    glow(
      Offset(w * (0.85 + 0.10 * math.sin(t)), h * (0.12 + 0.05 * math.cos(t))),
      w * 0.85,
      _rose.withValues(alpha: 0.26),
    );
    glow(
      Offset(w * (0.05 + 0.10 * math.cos(t * 2)), h * (0.38 + 0.06 * math.sin(t))),
      w * 0.80,
      _burgundy.withValues(alpha: 0.20),
    );
    glow(
      Offset(w * (0.95 - 0.08 * math.sin(t * 2)), h * (0.66 + 0.05 * math.sin(t * 3))),
      w * 0.75,
      _gold.withValues(alpha: 0.30),
    );
    glow(
      Offset(w * (0.15 + 0.12 * math.sin(t * 3)), h * (0.92 - 0.04 * math.cos(t))),
      w * 0.80,
      _lavender.withValues(alpha: 0.24),
    );

    // Two silk ribbons flowing across the screen.
    void ribbon(double y, double amp, double thick, Color color, double phase) {
      final top = Path()..moveTo(-20, h * y);
      final pts = <Offset>[];
      for (var x = -20.0; x <= w + 20; x += 10) {
        final yy = h * y + math.sin(x / w * 2.2 * math.pi + t + phase) * amp + math.sin(t * 2 + phase) * 10;
        pts.add(Offset(x, yy));
        top.lineTo(x, yy);
      }
      for (final p in pts.reversed) {
        top.lineTo(p.dx, p.dy + thick * (0.6 + 0.4 * math.sin(p.dx / w * math.pi)));
      }
      top.close();
      final bounds = Rect.fromLTWH(0, h * y - amp, w, amp * 2 + thick);
      canvas.drawPath(
        top,
        Paint()
          ..shader = LinearGradient(
            colors: [color.withValues(alpha: 0), color, color.withValues(alpha: 0.05)],
            stops: const [0, 0.5, 1],
          ).createShader(bounds),
      );
      // Bright thread along the top edge, like light on silk.
      final edge = Path()..addPolygon(pts, false);
      canvas.drawPath(
        edge,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: 0),
              Colors.white.withValues(alpha: 0.85),
              Colors.white.withValues(alpha: 0),
            ],
          ).createShader(bounds),
      );
    }

    ribbon(0.30, 30, 70, _burgundy.withValues(alpha: 0.13), 0);
    ribbon(0.72, 38, 90, _rose.withValues(alpha: 0.12), 2.1);

    // Light bubbles rising slowly, with a soft ring and a highlight.
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (final (x0, y0, r, phase) in _bubbles) {
      final y = ((y0 - (clock?.value ?? 0) * (0.6 + phase)) % 1.0) * (h + 60) - 30;
      final x = x0 * w + math.sin(t * 3 + phase * 10) * 14;
      final c = Offset(x, y);
      final tint = phase < 0.33 ? _rose : (phase < 0.66 ? _gold : _lavender);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.55), tint.withValues(alpha: 0.10)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
      ring.color = tint.withValues(alpha: 0.28);
      canvas.drawCircle(c, r, ring);
      canvas.drawCircle(
        c.translate(-r * 0.35, -r * 0.35),
        r * 0.18,
        Paint()..color = Colors.white.withValues(alpha: 0.8),
      );
    }
  }

  @override
  bool shouldRepaint(BackdropPainter old) => old.clock != clock;
}
