import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';

/// The picture for a category. Most use a Material icon; a few have a more
/// recognisable symbol: the snake (Rod of Asclepius) for pharmacies and a
/// real barber pole for barbers.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(
    this.category, {
    super.key,
    this.size = 24,
    this.color = Colors.white,
    this.faded = false,
    this.animated = false,
  });

  final Category? category;
  final double size;
  final Color color;

  /// Watermark style (big, see-through) used behind cards.
  final bool faded;

  /// Moving parts where an icon has them (the barber pole's turning stripes).
  final bool animated;

  @override
  Widget build(BuildContext context) {
    final c = category;
    final tint = faded ? color.withValues(alpha: 0.18) : color;
    if (c?.id == 'pharmacy') {
      return SizedBox.square(
        dimension: size,
        child: Center(
          child: FaIcon(FontAwesomeIcons.staffSnake, size: size * 0.86, color: tint),
        ),
      );
    }
    const fa = {
      'carpet': FontAwesomeIcons.rug,
      'shoes': FontAwesomeIcons.shoePrints,
      'spices': FontAwesomeIcons.pepperHot,
    };
    if (fa[c?.id] case final icon?) {
      return SizedBox.square(
        dimension: size,
        child: Center(
          child: FaIcon(icon, size: size * 0.82, color: tint),
        ),
      );
    }
    if (c?.id == 'barber') {
      return SizedBox.square(
        dimension: size,
        child: Opacity(
          opacity: faded ? 0.25 : 1,
          child: animated && !faded ? const _TurningPole() : CustomPaint(painter: BarberPolePainter()),
        ),
      );
    }
    return Icon(c?.icon ?? Icons.place_rounded, size: size, color: tint);
  }
}

/// The barber pole with its stripes turning, like the real thing.
class _TurningPole extends StatefulWidget {
  const _TurningPole();

  @override
  State<_TurningPole> createState() => _TurningPoleState();
}

class _TurningPoleState extends State<_TurningPole> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(painter: BarberPolePainter(phase: _c)),
  );
}

/// A classic barber pole: chrome caps and a glass tube with red, white and
/// blue spiral stripes.
class BarberPolePainter extends CustomPainter {
  BarberPolePainter({this.phase}) : super(repaint: phase);

  /// 0..1 turning the stripes upwards; null = still.
  final Animation<double>? phase;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final cx = size.width / 2;
    final top = (size.height - s) / 2;
    final w = s * 0.32; // tube width
    final capW = s * 0.44;
    final capH = s * 0.12;

    const chrome = LinearGradient(colors: [Color(0xFF8E9399), Color(0xFFF4F6F8), Color(0xFFB9BEC4), Color(0xFF6E737A)]);

    // Ball on top.
    final ball = Rect.fromCircle(center: Offset(cx, top + s * 0.06), radius: s * 0.055);
    canvas.drawOval(ball, Paint()..shader = chrome.createShader(ball));

    // Top and bottom caps.
    final topCap = Rect.fromCenter(center: Offset(cx, top + s * 0.17), width: capW, height: capH);
    final bottomCap = Rect.fromCenter(center: Offset(cx, top + s * 0.89), width: capW, height: capH);
    for (final cap in [topCap, bottomCap]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(cap, Radius.circular(capH / 2)),
        Paint()..shader = chrome.createShader(cap),
      );
    }

    // Glass tube with spiral stripes.
    final tube = Rect.fromLTRB(cx - w / 2, topCap.bottom - 1, cx + w / 2, bottomCap.top + 1);
    canvas.save();
    canvas.clipRRect(RRect.fromRectAndRadius(tube, Radius.circular(w * 0.18)));
    canvas.drawRect(tube, Paint()..color = Colors.white);
    final stripe = w * 0.42;
    final colors = [const Color(0xFFD7263D), const Color(0xFF1B4FBF)];
    var i = 0;
    final shift = (phase?.value ?? 0) * stripe * 3; // two stripes = one full turn
    for (var y = tube.top - w * 1.2 - stripe * 3 + (stripe * 3 - shift); y < tube.bottom + w; y += stripe * 1.5) {
      final path = Path()
        ..moveTo(tube.left, y)
        ..lineTo(tube.right, y - w * 0.75)
        ..lineTo(tube.right, y - w * 0.75 + stripe)
        ..lineTo(tube.left, y + stripe)
        ..close();
      canvas.drawPath(path, Paint()..color = colors[i++ % 2]);
    }
    // Glass shine and edge shading for a round look.
    canvas.drawRect(
      tube,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.black.withValues(alpha: 0.25),
            Colors.white.withValues(alpha: 0.35),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.3),
          ],
          stops: const [0, 0.3, 0.6, 1],
        ).createShader(tube),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(BarberPolePainter old) => old.phase != phase;
}
