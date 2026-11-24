import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The app's backdrop: a warm gradient, large soft glows of rose, burgundy
/// and gold, and a faint Arabic eight-pointed-star lattice.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF6F8), Color(0xFFFBEFF2), Color(0xFFF5E6EB)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _BackdropPainter()))),
        child,
      ]),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter();

  static const _cell = 60.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Soft colour glows.
    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final w = size.width, h = size.height;
    glow(Offset(w * 1.0, h * 0.08), w * 0.75, const Color(0xFFE91E63).withValues(alpha: 0.10));
    glow(Offset(-w * 0.1, h * 0.38), w * 0.70, const Color(0xFF800020).withValues(alpha: 0.08));
    glow(Offset(w * 0.95, h * 0.65), w * 0.65, const Color(0xFFD4A24C).withValues(alpha: 0.10));
    glow(Offset(w * 0.15, h * 0.95), w * 0.70, const Color(0xFFB8364F).withValues(alpha: 0.08));

    // Star lattice.
    final star = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = const Color(0xFF800020).withValues(alpha: 0.075);
    final dot = Paint()..color = const Color(0xFF800020).withValues(alpha: 0.07);
    for (var y = 0.0; y < h + _cell; y += _cell) {
      final row = (y / _cell).round();
      for (var x = (row.isOdd ? _cell / 2 : 0.0); x < w + _cell; x += _cell) {
        _drawStar(canvas, Offset(x, y), 12, star);
      }
    }
    for (var y = _cell / 2; y < h + _cell; y += _cell) {
      final row = (y / _cell).floor();
      for (var x = (row.isOdd ? 0.0 : _cell / 2); x < w + _cell; x += _cell) {
        canvas.drawCircle(Offset(x, y), 1.8, dot);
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
  bool shouldRepaint(_BackdropPainter old) => false;
}
