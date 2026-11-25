import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

/// The app's backdrop, "gold arabesque": a pearl and champagne base, rich
/// burgundy / rose / gold glows that drift slowly, a fine gold Arabic star
/// pattern with a gleam of light sweeping across it, and twinkling gold dust.
class AppBackground extends StatefulWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  State<AppBackground> createState() => _AppBackgroundState();
}

class _AppBackgroundState extends State<AppBackground> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: BackdropPainter.base),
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

  /// 0..1 over 40 s; null draws a still frame.
  final Animation<double>? clock;

  static const base = LinearGradient(
    colors: [Color(0xFFFFF8F2), Color(0xFFFCEFEF), Color(0xFFF6E4EA)],
    stops: [0, 0.5, 1],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const _burgundy = Color(0xFF800020);
  static const _rose = Color(0xFFD81B60);
  static const _gold = Color(0xFFC9973F);
  static const _plum = Color(0xFF7B3F8C);
  static const _cell = 76.0;

  static final _rnd = math.Random(5);
  static final _dust = List.generate(
    46,
    (_) => (_rnd.nextDouble(), _rnd.nextDouble(), 1.4 + _rnd.nextDouble() * 3.2, _rnd.nextDouble()),
  );

  // The pattern only depends on the size, so it is built once.
  static Size? _patternSize;
  static Path? _pattern;

  static Path _buildPattern(Size size) {
    final path = Path();
    final rows = (size.height / _cell).ceil() + 1;
    final cols = (size.width / _cell).ceil() + 1;
    for (var row = 0; row <= rows; row++) {
      for (var col = 0; col <= cols; col++) {
        final c = Offset(col * _cell + (row.isOdd ? _cell / 2 : 0), row * _cell * 0.86);
        // Eight-pointed star (two squares) inside an octagon ring.
        for (final turn in [0.0, math.pi / 4]) {
          _poly(path, c, 15, 4, turn);
        }
        _poly(path, c, 25, 8, math.pi / 8);
        // Petals joining the ring to the neighbours.
        for (var k = 0; k < 6; k++) {
          final a = k * math.pi / 3;
          final p1 = c + Offset(math.cos(a), math.sin(a)) * 25;
          final p2 = c + Offset(math.cos(a), math.sin(a)) * (_cell * 0.5);
          path
            ..moveTo(p1.dx, p1.dy)
            ..lineTo(p2.dx, p2.dy);
        }
        path.addOval(Rect.fromCircle(center: c, radius: 3));
      }
    }
    return path;
  }

  static void _poly(Path path, Offset c, double r, int sides, double turn) {
    for (var i = 0; i <= sides; i++) {
      final a = turn + i * 2 * math.pi / sides;
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final v = clock?.value ?? 0.3;
    final t = v * 2 * math.pi;

    void glow(Offset c, double r, Color color) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color,
              color.withValues(alpha: color.a * 0.35),
              color.withValues(alpha: 0),
            ],
            stops: const [0, 0.5, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    // Rich colour glows drifting on slow loops.
    glow(
      Offset(w * (0.92 + 0.06 * math.sin(t)), h * (0.06 + 0.04 * math.cos(t))),
      w * 0.9,
      _burgundy.withValues(alpha: 0.24),
    );
    glow(
      Offset(w * (0.02 + 0.08 * math.cos(t)), h * (0.40 + 0.05 * math.sin(t * 2))),
      w * 0.75,
      _rose.withValues(alpha: 0.17),
    );
    glow(
      Offset(w * (0.98 - 0.07 * math.sin(t * 2)), h * (0.70 + 0.04 * math.cos(t))),
      w * 0.8,
      _gold.withValues(alpha: 0.30),
    );
    glow(
      Offset(w * (0.10 + 0.08 * math.sin(t)), h * (0.98 - 0.03 * math.sin(t * 2))),
      w * 0.8,
      _plum.withValues(alpha: 0.18),
    );

    // Gold arabesque: faint in the middle (where the content is), richer at the edges.
    if (_patternSize != size) {
      _pattern = _buildPattern(size);
      _patternSize = size;
    }
    final pattern = _pattern!;
    final full = Offset.zero & size;
    canvas.drawPath(
      pattern,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..shader = RadialGradient(
          radius: 0.9,
          colors: [_gold.withValues(alpha: 0.10), _gold.withValues(alpha: 0.30)],
        ).createShader(full),
    );

    // Gleams of light gliding over the gold lines without pause: a repeating
    // band that moves steadily, so one is always on screen.
    final period = w * 0.95;
    final shift = v * period * 8; // whole periods per loop: seamless restart
    canvas.drawPath(
      pattern,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = ui.Gradient.linear(
          Offset(shift, 0),
          Offset(shift + period, period * 0.55),
          [
            const Color(0x00FFE7A8),
            const Color(0xF2FFE7A8),
            const Color(0xFFFFFFFF),
            const Color(0xF2FFE7A8),
            const Color(0x00FFE7A8),
            const Color(0x00FFE7A8),
          ],
          const [0.0, 0.16, 0.2, 0.24, 0.4, 1.0],
          TileMode.repeated,
        ),
    );

    // Twinkling gold dust.
    // Gold dust drifting up steadily while it twinkles (never vanishes).
    for (final (x, y, r, phase) in _dust) {
      final tw = 0.5 + 0.5 * math.sin(t * 6 + phase * 30);
      final yy = ((y - v * (1 + (phase * 3).floor())) % 1.0) * (h + 20) - 10;
      final c = Offset(x * w + math.sin(t * 2 + phase * 12) * 8, yy);
      final color = phase < 0.6 ? const Color(0xFFE2B25A) : Colors.white;
      _sparkle(canvas, c, r * (0.7 + 0.5 * tw), color.withValues(alpha: 0.45 + 0.5 * tw));
    }

    // Soft frame of colour at the edges.
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          radius: 1.1,
          colors: [Colors.transparent, _burgundy.withValues(alpha: 0.07)],
          stops: const [0.65, 1],
        ).createShader(full),
    );
  }

  /// A four-pointed twinkle with a soft halo.
  void _sparkle(Canvas canvas, Offset c, double r, Color color) {
    final p = Path()
      ..moveTo(c.dx, c.dy - r * 2)
      ..quadraticBezierTo(c.dx, c.dy, c.dx + r * 2, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy + r * 2)
      ..quadraticBezierTo(c.dx, c.dy, c.dx - r * 2, c.dy)
      ..quadraticBezierTo(c.dx, c.dy, c.dx, c.dy - r * 2)
      ..close();
    canvas.drawCircle(c, r * 1.6, Paint()..color = color.withValues(alpha: color.a * 0.25));
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(BackdropPainter old) => old.clock != clock;
}
