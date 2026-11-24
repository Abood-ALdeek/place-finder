import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The app's backdrop: a soft warm gradient with a very faint Arabic
/// eight-pointed-star lattice in burgundy.
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFFFFF8FA), Color(0xFFFBF1F4), Color(0xFFF6EAEE)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(children: [
        const Positioned.fill(child: RepaintBoundary(child: CustomPaint(painter: _StarLatticePainter()))),
        child,
      ]),
    );
  }
}

class _StarLatticePainter extends CustomPainter {
  const _StarLatticePainter();

  static const _cell = 64.0;

  @override
  void paint(Canvas canvas, Size size) {
    final star = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0xFF800020).withValues(alpha: 0.055);
    final dot = Paint()..color = const Color(0xFF800020).withValues(alpha: 0.05);

    for (var y = 0.0; y < size.height + _cell; y += _cell) {
      final row = (y / _cell).round();
      for (var x = (row.isOdd ? _cell / 2 : 0.0); x < size.width + _cell; x += _cell) {
        _drawStar(canvas, Offset(x, y), 13, star);
      }
    }
    // Small dots between the stars.
    for (var y = _cell / 2; y < size.height + _cell; y += _cell) {
      final row = (y / _cell).floor();
      for (var x = (row.isOdd ? 0.0 : _cell / 2); x < size.width + _cell; x += _cell) {
        canvas.drawCircle(Offset(x, y), 1.6, dot);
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
  bool shouldRepaint(_StarLatticePainter old) => false;
}
