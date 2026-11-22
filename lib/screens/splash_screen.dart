import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../services/location_service.dart';
import '../widgets/app_logo.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

/// Animated launch screen: map streets draw themselves on a slowly moving
/// wine background, the pin drops in and bounces with a ripple, then the
/// name slides in with a shine. Meanwhile the location is warmed up.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  static const _total = Duration(milliseconds: 2600);

  late final _main = AnimationController(vsync: this, duration: _total)..forward();
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  Animation<double> _interval(double a, double b, [Curve curve = Curves.easeOut]) =>
      CurvedAnimation(parent: _main, curve: Interval(a, b, curve: curve));

  late final _streets = _interval(0.0, 0.55, Curves.easeInOut);
  late final _drop = _interval(0.12, 0.42, Curves.easeIn);
  late final _bounce = _interval(0.42, 0.62, Curves.elasticOut);
  late final _ripple = _interval(0.42, 0.85);
  late final _title = _interval(0.55, 0.78);
  late final _shine = _interval(0.70, 0.95, Curves.easeInOut);
  late final _tagline = _interval(0.70, 0.90);
  late final _bar = _interval(0.30, 1.0, Curves.easeInOut);

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final locating = LocationService().locate(ask: false).timeout(const Duration(seconds: 3), onTimeout: () {
      return const LocationResult.fail(LocationError.unavailable);
    });
    await Future.wait([Future<void>.delayed(_total + const Duration(milliseconds: 250)), locating]);
    if (!mounted) return;
    final firstRun = !AppServices.of(context).settings.seenOnboarding;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (_, _, _) => firstRun ? const OnboardingScreen() : const HomeScreen(),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween(begin: 1.04, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
          child: child,
        ),
      ),
    ));
  }

  @override
  void dispose() {
    _main.dispose();
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge([_main, _loop]),
        builder: (context, _) {
          // The pin falls from above the screen, then settles with a bounce.
          final dropY = (1 - _drop.value) * -size.height * 0.55;
          final squash = _drop.value >= 1 ? 1 - 0.12 * math.sin(_bounce.value * math.pi) : 1.0;
          return Stack(fit: StackFit.expand, children: [
            // Slowly drifting gradient.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: const [Color(0xFF2E0713), Color(0xFF800020), Color(0xFFB0384F)],
                  begin: Alignment(-1 + math.sin(_loop.value * 2 * math.pi) * 0.4, -1),
                  end: Alignment(1, 1 + math.cos(_loop.value * 2 * math.pi) * 0.4),
                ),
              ),
            ),
            // Map streets drawing themselves.
            CustomPaint(painter: _StreetsPainter(_streets.value)),
            // Soft glow in the middle.
            Center(
              child: Container(
                width: size.width * 0.9,
                height: size.width * 0.9,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(colors: [Colors.white.withValues(alpha: 0.10), Colors.transparent]),
                ),
              ),
            ),
            // Landing ripple.
            if (_ripple.value > 0 && _ripple.value < 1)
              Center(
                child: Transform.translate(
                  offset: const Offset(0, 62),
                  child: CustomPaint(size: const Size(260, 90), painter: _RipplePainter(_ripple.value)),
                ),
              ),
            Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Transform.translate(
                  offset: Offset(0, dropY),
                  child: Transform.scale(
                    scaleX: 2 - squash,
                    scaleY: squash,
                    alignment: Alignment.bottomCenter,
                    child: Opacity(
                      opacity: _drop.value.clamp(0.0, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          boxShadow: const [
                            BoxShadow(color: Color(0x80000000), blurRadius: 34, offset: Offset(0, 16)),
                          ],
                        ),
                        child: const AppLogo(size: 128),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 30),
                Opacity(
                  opacity: _title.value,
                  child: Transform.translate(
                    offset: Offset(0, 24 * (1 - _title.value)),
                    child: ShaderMask(
                      // A light sweep across the name.
                      shaderCallback: (rect) => LinearGradient(
                        colors: const [Colors.white, Color(0xFFFFE3EA), Colors.white],
                        stops: [
                          (_shine.value - 0.2).clamp(0.0, 1.0),
                          _shine.value.clamp(0.0, 1.0),
                          (_shine.value + 0.2).clamp(0.0, 1.0),
                        ],
                      ).createShader(rect),
                      child: Text(
                        s.appTitle,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                          shadows: [Shadow(color: Color(0x55000000), blurRadius: 12, offset: Offset(0, 4))],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Opacity(
                  opacity: _tagline.value,
                  child: Text(s.tagline,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 16, letterSpacing: 0.3)),
                ),
              ]),
            ),
            // Slim loading bar and credits.
            Positioned(
              left: size.width * 0.3,
              right: size.width * 0.3,
              bottom: 64,
              child: Column(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: _bar.value,
                    minHeight: 4,
                    backgroundColor: Colors.white.withValues(alpha: 0.15),
                    valueColor: const AlwaysStoppedAnimation(Colors.white),
                  ),
                ),
                const SizedBox(height: 14),
                Opacity(
                  opacity: _tagline.value * 0.7,
                  child: Text('v1.0', style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 12)),
                ),
              ]),
            ),
          ]);
        },
      ),
    );
  }
}

/// Faint map: a grid of streets plus a few avenues, drawn progressively.
class _StreetsPainter extends CustomPainter {
  _StreetsPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final rnd = math.Random(7); // same layout every launch
    final minor = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..strokeWidth = 1.2;
    final major = Paint()
      ..color = Colors.white.withValues(alpha: 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    var i = 0;
    for (var x = 0.0; x < size.width; x += 46 + rnd.nextDouble() * 30, i++) {
      final reveal = ((progress * 1.4) - i * 0.03).clamp(0.0, 1.0);
      canvas.drawLine(Offset(x, 0), Offset(x + 20, size.height * reveal), minor);
    }
    i = 0;
    for (var y = 0.0; y < size.height; y += 52 + rnd.nextDouble() * 34, i++) {
      final reveal = ((progress * 1.4) - i * 0.025).clamp(0.0, 1.0);
      canvas.drawLine(Offset(0, y), Offset(size.width * reveal, y - 30), minor);
    }
    // Two curved avenues.
    final p1 = Path()
      ..moveTo(-20, size.height * 0.22)
      ..quadraticBezierTo(size.width * 0.5, size.height * 0.36, size.width + 20, size.height * 0.18);
    final p2 = Path()
      ..moveTo(size.width * 0.15, size.height + 20)
      ..quadraticBezierTo(size.width * 0.35, size.height * 0.55, size.width * 0.9, -20);
    for (final p in [p1, p2]) {
      for (final metric in p.computeMetrics()) {
        canvas.drawPath(metric.extractPath(0, metric.length * progress), major);
      }
    }
  }

  @override
  bool shouldRepaint(_StreetsPainter old) => old.progress != progress;
}

/// Two flattened rings spreading where the pin lands.
class _RipplePainter extends CustomPainter {
  _RipplePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (var i = 0; i < 2; i++) {
      final p = (t - i * 0.25).clamp(0.0, 1.0);
      if (p <= 0) continue;
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 60 + p * 200, height: 16 + p * 54),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white.withValues(alpha: (1 - p) * 0.45),
      );
    }
  }

  @override
  bool shouldRepaint(_RipplePainter old) => old.t != t;
}
