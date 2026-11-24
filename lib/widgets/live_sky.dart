import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../services/weather_service.dart';

/// A full-screen animated sky that matches the real weather: sun rays,
/// drifting clouds, rain, snow, fog, stars and moon at night, and lightning
/// flashes in a storm.
class LiveSky extends StatefulWidget {
  const LiveSky({super.key, required this.colors, this.sky, this.day = true, required this.child});

  final List<Color> colors;

  /// Null while loading: only the gradient is drawn.
  final Sky? sky;
  final bool day;
  final Widget child;

  @override
  State<LiveSky> createState() => _LiveSkyState();
}

class _LiveSkyState extends State<LiveSky> with SingleTickerProviderStateMixin {
  late final _clock = AnimationController(vsync: this, duration: const Duration(seconds: 40))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // Cross-fade between skies when the weather changes.
      key: ValueKey(widget.colors.first),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 700),
      builder: (context, fade, child) => DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: widget.colors,
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(children: [
          Positioned.fill(
            child: Opacity(
              opacity: fade,
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: SkyPainter(_clock, sky: widget.sky, day: widget.day),
                ),
              ),
            ),
          ),
          child!,
        ]),
      ),
      child: widget.child,
    );
  }
}

class SkyPainter extends CustomPainter {
  SkyPainter(this.clock, {required this.sky, required this.day}) : super(repaint: clock);

  final Animation<double> clock;
  final Sky? sky;
  final bool day;

  // Fixed pseudo-random layout so things don't jump between frames.
  static final _rnd = math.Random(7);
  static final _stars = List.generate(70, (_) => (_rnd.nextDouble(), _rnd.nextDouble() * 0.6, _rnd.nextDouble()));
  static final _drops = List.generate(90, (_) => (_rnd.nextDouble(), _rnd.nextDouble(), 0.6 + _rnd.nextDouble() * 0.6));
  static final _flakes = List.generate(60, (_) => (_rnd.nextDouble(), _rnd.nextDouble(), 2 + _rnd.nextDouble() * 3));

  /// Seconds since the loop started (0..40).
  double get _sec => clock.value * 40;

  @override
  void paint(Canvas canvas, Size size) {
    final s = sky;
    if (s == null) return;
    final cloudy = s != Sky.clear;
    if (!day) {
      _drawStars(canvas, size, dim: cloudy ? 0.35 : 1);
      if (s == Sky.clear || s == Sky.partly) _drawMoon(canvas, size);
    } else if (s == Sky.clear || s == Sky.partly) {
      _drawSun(canvas, size);
    }
    switch (s) {
      case Sky.clear:
        break;
      case Sky.partly:
        _drawClouds(canvas, size, count: 3, alpha: day ? 0.75 : 0.25, dark: false);
      case Sky.cloudy:
        _drawClouds(canvas, size, count: 6, alpha: day ? 0.55 : 0.22, dark: false);
      case Sky.fog:
        _drawFog(canvas, size);
      case Sky.drizzle:
        _drawClouds(canvas, size, count: 5, alpha: 0.35, dark: true);
        _drawRain(canvas, size, amount: 0.4, speed: 0.6);
      case Sky.rain:
        _drawClouds(canvas, size, count: 6, alpha: 0.4, dark: true);
        _drawRain(canvas, size, amount: 1, speed: 1);
      case Sky.snow:
        _drawClouds(canvas, size, count: 4, alpha: 0.4, dark: false);
        _drawSnow(canvas, size);
      case Sky.storm:
        _drawClouds(canvas, size, count: 7, alpha: 0.45, dark: true);
        _drawRain(canvas, size, amount: 1, speed: 1.4);
        _drawLightning(canvas, size);
    }
  }

  void _drawSun(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.82, size.height * 0.09);
    final pulse = 1 + 0.06 * math.sin(_sec * 2 * math.pi / 5);
    // Wide warm glow.
    canvas.drawCircle(
      c,
      size.width * 0.75,
      Paint()
        ..shader = RadialGradient(colors: [
          const Color(0xFFFFF3C4).withValues(alpha: 0.55),
          const Color(0xFFFFD54F).withValues(alpha: 0.18),
          const Color(0x00FFD54F),
        ], stops: const [0, 0.35, 1])
            .createShader(Rect.fromCircle(center: c, radius: size.width * 0.75)),
    );
    // Slowly turning rays.
    final rays = Paint()..color = Colors.white.withValues(alpha: 0.10);
    final turn = _sec * 2 * math.pi / 40;
    for (var i = 0; i < 12; i++) {
      final a = turn + i * math.pi / 6;
      final path = Path()
        ..moveTo(c.dx, c.dy)
        ..lineTo(c.dx + math.cos(a - 0.07) * size.width, c.dy + math.sin(a - 0.07) * size.width)
        ..lineTo(c.dx + math.cos(a + 0.07) * size.width, c.dy + math.sin(a + 0.07) * size.width)
        ..close();
      canvas.drawPath(path, rays);
    }
    canvas.drawCircle(c, 46 * pulse, Paint()..color = const Color(0xFFFFF8E1).withValues(alpha: 0.9));
    canvas.drawCircle(c, 38, Paint()..color = const Color(0xFFFFE082));
  }

  void _drawMoon(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.82, size.height * 0.10);
    canvas.drawCircle(
      c,
      150,
      Paint()
        ..shader = RadialGradient(colors: [Colors.white.withValues(alpha: 0.22), Colors.white.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: c, radius: 150)),
    );
    // Crescent: a bright disc with a sky-coloured bite.
    canvas.saveLayer(Rect.fromCircle(center: c, radius: 40), Paint());
    canvas.drawCircle(c, 32, Paint()..color = const Color(0xFFFFF6D5));
    canvas.drawCircle(c + const Offset(-14, -8), 28, Paint()..blendMode = BlendMode.clear);
    canvas.restore();
  }

  void _drawStars(Canvas canvas, Size size, {required double dim}) {
    final p = Paint();
    for (final (x, y, phase) in _stars) {
      final twinkle = 0.45 + 0.55 * (0.5 + 0.5 * math.sin(_sec * 1.6 + phase * 20));
      p.color = Colors.white.withValues(alpha: twinkle * 0.9 * dim);
      canvas.drawCircle(Offset(x * size.width, y * size.height), phase > 0.85 ? 1.8 : 1.1, p);
    }
  }

  void _drawClouds(Canvas canvas, Size size, {required int count, required double alpha, required bool dark}) {
    final color = dark ? const Color(0xFF2E3442) : Colors.white;
    for (var i = 0; i < count; i++) {
      final speed = 8 + (i % 3) * 5; // px per second
      final w = size.width * (0.45 + (i % 3) * 0.12);
      final span = size.width + w * 2;
      final x = ((i * 0.37 * span) + _sec * speed) % span - w;
      final y = size.height * (0.06 + (i * 0.11) % 0.55);
      _cloud(canvas, Offset(x, y), w, color.withValues(alpha: alpha * (0.7 + (i % 2) * 0.3)));
    }
  }

  void _cloud(Canvas canvas, Offset o, double w, Color color) {
    final p = Paint()
      ..color = color
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    final h = w * 0.32;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(o.dx, o.dy + h * 0.45, w, h * 0.55), Radius.circular(h)), p);
    canvas.drawCircle(Offset(o.dx + w * 0.30, o.dy + h * 0.55), h * 0.42, p);
    canvas.drawCircle(Offset(o.dx + w * 0.55, o.dy + h * 0.38), h * 0.55, p);
    canvas.drawCircle(Offset(o.dx + w * 0.78, o.dy + h * 0.6), h * 0.36, p);
  }

  void _drawRain(Canvas canvas, Size size, {required double amount, required double speed}) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.38)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    final n = (_drops.length * amount).round();
    for (var i = 0; i < n; i++) {
      final (x, y0, v) = _drops[i];
      final y = (y0 + _sec * 0.9 * v * speed) % 1.0;
      final start = Offset(x * size.width + y * 30, y * size.height);
      canvas.drawLine(start, start + Offset(4, 16 * v), p);
    }
  }

  void _drawSnow(Canvas canvas, Size size) {
    final p = Paint()..color = Colors.white.withValues(alpha: 0.85);
    for (final (x, y0, r) in _flakes) {
      final y = (y0 + _sec * 0.05 * (r / 3)) % 1.0;
      final sway = math.sin(_sec + x * 10) * 12;
      canvas.drawCircle(Offset(x * size.width + sway, y * size.height), r, p);
    }
  }

  void _drawFog(Canvas canvas, Size size) {
    for (var i = 0; i < 5; i++) {
      final y = size.height * (0.15 + i * 0.17);
      final dx = math.sin(_sec * 2 * math.pi / 40 + i) * 40;
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(-60 + dx, y, size.width + 120, 46), const Radius.circular(30)),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.18)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
      );
    }
  }

  void _drawLightning(Canvas canvas, Size size) {
    // A double flash every ~8 seconds.
    final t = _sec % 8;
    final on = (t > 0 && t < 0.12) || (t > 0.25 && t < 0.33);
    if (!on) return;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white.withValues(alpha: 0.22));
    final x = size.width * (0.25 + ((_sec ~/ 8) % 3) * 0.22);
    final bolt = Path()..moveTo(x, size.height * 0.05);
    var px = x;
    for (var i = 1; i <= 6; i++) {
      px += (i.isOdd ? 1 : -1) * 18;
      bolt.lineTo(px, size.height * (0.05 + i * 0.05));
    }
    canvas.drawPath(
      bolt,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = Colors.white.withValues(alpha: 0.9),
    );
  }

  @override
  bool shouldRepaint(SkyPainter old) => old.sky != sky || old.day != day;
}
