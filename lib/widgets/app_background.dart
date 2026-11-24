import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The app's backdrop: a warm rose gradient, a soft burgundy wash flowing
/// down from the top, gentle waves, glowing colour spots and an Arabic
/// eight-pointed-star lattice.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFBE9EE), Color(0xFFF8F0F2), Color(0xFFF3E3E8)],
          stops: [0, 0.45, 1],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: BackdropPainter()))),
        child,
      ]),
    );
  }
}

class BackdropPainter extends CustomPainter {
  const BackdropPainter();

  static const _burgundy = Color(0xFF800020);
  static const _cell = 56.0;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Colour spots.
    glow(Offset(w * 0.95, h * 0.10), w * 0.80, const Color(0xFFE91E63).withValues(alpha: 0.20));
    glow(Offset(-w * 0.05, h * 0.42), w * 0.75, _burgundy.withValues(alpha: 0.16));
    glow(Offset(w * 1.0, h * 0.70), w * 0.70, const Color(0xFFD4A24C).withValues(alpha: 0.22));
    glow(Offset(w * 0.10, h * 0.98), w * 0.75, const Color(0xFFC2185B).withValues(alpha: 0.16));

    // Gentle waves across the screen.
    for (final (y, alpha, amp) in [(0.30, 0.10, 26.0), (0.58, 0.08, 34.0), (0.86, 0.10, 28.0)]) {
      final path = Path()..moveTo(0, h * y);
      for (var x = 0.0; x <= w; x += 8) {
        path.lineTo(x, h * y + math.sin(x / w * 2 * math.pi) * amp);
      }
      path
        ..lineTo(w, h * y + 140)
        ..lineTo(0, h * y + 140)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_burgundy.withValues(alpha: alpha), _burgundy.withValues(alpha: 0)],
          ).createShader(Rect.fromLTWH(0, h * y - amp, w, 140 + amp)),
      );
    }

    // Star lattice.
    final star = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = _burgundy.withValues(alpha: 0.11);
    final dot = Paint()..color = _burgundy.withValues(alpha: 0.10);
    for (var y = 0.0; y < h + _cell; y += _cell) {
      final row = (y / _cell).round();
      for (var x = (row.isOdd ? _cell / 2 : 0.0); x < w + _cell; x += _cell) {
        _drawStar(canvas, Offset(x, y), 12, star);
      }
    }
    for (var y = _cell / 2; y < h + _cell; y += _cell) {
      final row = (y / _cell).floor();
      for (var x = (row.isOdd ? 0.0 : _cell / 2); x < w + _cell; x += _cell) {
        canvas.drawCircle(Offset(x, y), 2, dot);
      }
    }
  }

  /// Eight-pointed star made of two overlapping squares.
  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    for (final turn in [0.0, math.pi / 4]) {
      final path = Path();
      for (var i = 0; i < 4; i++) {
        final a = turn + i * math.pi / 2;
        final p = c + Offset(math.cos(a), math.sin(a)) * r;
        if (i == 0) {
          path.moveTo(p.dx, p.dy);
        } else {
          path.lineTo(p.dx, p.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(BackdropPainter old) => false;
}
