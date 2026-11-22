import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../services/location_service.dart';
import '../widgets/app_logo.dart';
import 'home_screen.dart';

/// Animated launch screen. It starts finding the user's location while the
/// logo animates, so the home screen opens with the position ready.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  late final _logoScale = CurvedAnimation(parent: _intro, curve: const Interval(0, 0.6, curve: Curves.elasticOut));
  late final _logoFade = CurvedAnimation(parent: _intro, curve: const Interval(0, 0.3, curve: Curves.easeOut));
  late final _textFade = CurvedAnimation(parent: _intro, curve: const Interval(0.35, 0.8, curve: Curves.easeOut));
  late final _dotsFade = CurvedAnimation(parent: _intro, curve: const Interval(0.7, 1, curve: Curves.easeOut));

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    // Location only warms up here; the home screen handles any problem.
    final locating = LocationService().locate(ask: false).timeout(const Duration(seconds: 3), onTimeout: () {
      return const LocationResult.fail(LocationError.unavailable);
    });
    await Future.wait([Future<void>.delayed(const Duration(milliseconds: 2000)), locating]);
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder<void>(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, _, _) => const HomeScreen(),
      transitionsBuilder: (_, animation, _, child) => FadeTransition(opacity: animation, child: child),
    ));
  }

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF3A0A18), Color(0xFF800020), Color(0xFFA8324A)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Stack(alignment: Alignment.center, children: [
          // Expanding rings behind the logo, like a location radar.
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, _) => CustomPaint(
              size: const Size.square(320),
              painter: _RingsPainter(_pulse.value),
            ),
          ),
          Column(mainAxisSize: MainAxisSize.min, children: [
            FadeTransition(
              opacity: _logoFade,
              child: ScaleTransition(
                scale: _logoScale,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(40),
                    boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 30, offset: Offset(0, 12))],
                  ),
                  child: const AppLogo(size: 128),
                ),
              ),
            ),
            const SizedBox(height: 28),
            FadeTransition(
              opacity: _textFade,
              child: SlideTransition(
                position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(_textFade),
                child: Column(children: [
                  Text(s.appTitle,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 34, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                  const SizedBox(height: 6),
                  Text(s.tagline, style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 16)),
                ]),
              ),
            ),
          ]),
          Positioned(
            bottom: 70,
            child: FadeTransition(
              opacity: _dotsFade,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (_, _) => Row(children: [
                  for (var i = 0; i < 3; i++)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(
                          alpha: 0.35 + 0.65 * (((_pulse.value * 3 - i) % 3) < 1 ? 1 : 0),
                        ),
                        shape: BoxShape.circle,
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    for (var i = 0; i < 3; i++) {
      final p = (t + i / 3) % 1;
      canvas.drawCircle(
        center,
        70 + p * 90,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white.withValues(alpha: (1 - p) * 0.25),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => old.t != t;
}
