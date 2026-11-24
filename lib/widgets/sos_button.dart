import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'motion.dart' show PressScale;

/// The emergency button: a glossy red octagon (the shape of a stop sign,
/// known everywhere) with a white rim, bold "SOS", and octagon rings that
/// pulse out from it.
class SosButton extends StatefulWidget {
  const SosButton({super.key, required this.onTap, required this.tooltip, this.size = 48});

  final VoidCallback onTap;
  final String tooltip;
  final double size;

  @override
  State<SosButton> createState() => _SosButtonState();
}

class _SosButtonState extends State<SosButton> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2000))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Tooltip(
      message: widget.tooltip,
      child: Semantics(
        button: true,
        label: widget.tooltip,
        child: GestureDetector(
          onTap: widget.onTap,
          child: PressScale(
            scale: 0.88,
            child: SizedBox.square(
              dimension: widget.size,
              child: CustomPaint(
                painter: SosPainter(still ? const AlwaysStoppedAnimation(0.3) : _c),
                child: Center(
                  child: Text(
                    'SOS',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: widget.size * 0.27,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                      height: 1,
                      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 3, offset: Offset(0, 1))],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class SosPainter extends CustomPainter {
  SosPainter(this.clock) : super(repaint: clock);
  final Animation<double> clock;

  /// Regular octagon with a flat top.
  static Path octagon(Offset c, double r) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = math.pi / 8 + i * math.pi / 4;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    final t = clock.value;

    // Two octagon rings spreading out.
    for (final shift in [0.0, 0.5]) {
      final k = (t + shift) % 1;
      canvas.drawPath(
        octagon(c, r + k * 13),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = 2.4 * (1 - k)
          ..color = const Color(0xFFFF8A80).withValues(alpha: 0.85 * (1 - k)),
      );
    }

    // Breathing red glow.
    final breathe = 0.5 + 0.5 * math.sin(t * 2 * math.pi);
    canvas.drawPath(
      octagon(c, r),
      Paint()
        ..color = const Color(0xFFFF1744).withValues(alpha: 0.35 + 0.25 * breathe)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );

    // White rim.
    final rimPath = octagon(c, r);
    canvas.drawPath(rimPath, Paint()..color = Colors.white);

    // Red body with depth.
    final body = octagon(c, r - 3);
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFF5A5F), Color(0xFFE53935), Color(0xFFB71C1C)],
          stops: [0, 0.5, 1],
        ).createShader(rect),
    );

    // Thin inner line, like a road sign.
    canvas.drawPath(
      octagon(c, r - 5.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = Colors.white.withValues(alpha: 0.55),
    );

    // Glossy shine over the top half.
    canvas.save();
    canvas.clipPath(body);
    canvas.drawOval(
      Rect.fromCenter(center: c.translate(0, -r * 0.55), width: r * 1.9, height: r * 1.1),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white.withValues(alpha: 0.45), Colors.white.withValues(alpha: 0.0)],
        ).createShader(Rect.fromCenter(center: c.translate(0, -r * 0.55), width: r * 1.9, height: r * 1.1)),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(SosPainter old) => false;
}
