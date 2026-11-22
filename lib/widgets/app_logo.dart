import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

enum LogoBackground { none, rounded, square }

/// The app logo: a white map pin with a magnifying glass inside, on a
/// burgundy gradient. Drawn in code so the in-app logo, the launcher icon and
/// the splash image (exported by tool/render_icons_test.dart) all match.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 56, this.background = LogoBackground.rounded});

  final double size;
  final LogoBackground background;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: LogoPainter(background: background)),
    );
  }
}

class LogoPainter extends CustomPainter {
  const LogoPainter({this.background = LogoBackground.rounded, this.scale = 1.0});

  final LogoBackground background;

  /// Shrinks the pin (e.g. 0.62 keeps it inside Android's adaptive-icon
  /// safe zone).
  final double scale;

  static const _bg = [Color(0xFF4A0D1F), Color(0xFF800020), Color(0xFFB8364F)];
  static const _burgundy = Color(0xFF800020);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final rect = Offset.zero & Size.square(s);

    if (background != LogoBackground.none) {
      final paint = Paint()
        ..shader = const LinearGradient(colors: _bg, begin: Alignment.topLeft, end: Alignment.bottomRight)
            .createShader(rect);
      if (background == LogoBackground.rounded) {
        canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(s * 0.26)), paint);
      } else {
        canvas.drawRect(rect, paint);
      }
      // Soft light in the top corner for depth.
      canvas.drawCircle(
        Offset(s * 0.18, s * 0.12),
        s * 0.55,
        Paint()
          ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.16), Colors.transparent])
              .createShader(Rect.fromCircle(center: Offset(s * 0.18, s * 0.12), radius: s * 0.55)),
      );
    }

    canvas.save();
    canvas.translate(s / 2, s / 2);
    canvas.scale(scale);
    canvas.translate(-s / 2, -s / 2);

    // Shadow under the pin.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(s * 0.5, s * 0.84), width: s * 0.26, height: s * 0.06),
      Paint()..color = Colors.black.withValues(alpha: 0.22),
    );

    // Pin: a circle whose sides run down to a point.
    final c = Offset(s * 0.5, s * 0.40);
    final r = s * 0.24;
    final tip = Offset(s * 0.5, s * 0.82);
    final d = (tip - c).distance;
    final a = math.acos(r / d); // angle from the downward axis to the tangent
    final down = math.pi / 2;
    final pin = Path()
      ..moveTo(tip.dx, tip.dy)
      ..lineTo(c.dx + r * math.cos(down - a), c.dy + r * math.sin(down - a))
      ..arcTo(Rect.fromCircle(center: c, radius: r), down - a, -(2 * math.pi - 2 * a), false)
      ..close();
    canvas.drawPath(pin, Paint()..color = Colors.white);

    // Magnifying glass inside the pin head.
    final lens = c.translate(-s * 0.02, -s * 0.02);
    final lensR = s * 0.095;
    final stroke = Paint()
      ..color = _burgundy
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.036
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(lens, lensR, stroke);
    final h0 = lens + Offset(math.cos(math.pi / 4), math.sin(math.pi / 4)) * (lensR + s * 0.01);
    final h1 = lens + Offset(math.cos(math.pi / 4), math.sin(math.pi / 4)) * (lensR + s * 0.075);
    canvas.drawLine(h0, h1, stroke..strokeWidth = s * 0.045);

    canvas.restore();
  }

  @override
  bool shouldRepaint(LogoPainter old) => old.background != background || old.scale != scale;
}
