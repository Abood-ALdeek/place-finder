import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// How an icon moves when it comes alive.
enum IconMove { pop, wiggle, heartbeat, bounce, float, spin }

IconMove moveFor(String? id) => switch (id) {
  'pharmacy' || 'restaurant' || 'cafe' || 'bakery' || 'sweets' || 'juice' || 'barber' => IconMove.wiggle,
  'hospital' || 'clinic' || 'dentist' || 'lab' || 'emergency' => IconMove.heartbeat,
  'fuel' || 'ev_charging' || 'car_wash' || 'car_repair' || 'parking' || 'gym' || 'stadium' => IconMove.bounce,
  'mosque' || 'church' || 'park' || 'sea' || 'river' || 'hotel' || 'airport' => IconMove.float,
  'roastery' || 'atm' || 'exchange' || 'bank' => IconMove.spin,
  _ => IconMove.pop,
};

/// Brings an icon to life now and then: a short move (pop, wiggle, heartbeat,
/// bounce…) with a light sweep. Each icon waits a different time, so the
/// grid twinkles instead of moving all at once. Nothing ticks between moves,
/// so it costs no battery while idle.
class LivelyIcon extends StatefulWidget {
  const LivelyIcon({super.key, required this.seed, required this.move, required this.child, this.shineRadius = 16});

  /// Used to spread the timing ("pharmacy" and "bank" move at different moments).
  final String seed;
  final IconMove move;
  final Widget child;
  final double shineRadius;

  @override
  State<LivelyIcon> createState() => _LivelyIconState();
}

class _LivelyIconState extends State<LivelyIcon> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));
  Timer? _timer;
  late final int _hash = widget.seed.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0x7fffffff);

  @override
  void initState() {
    super.initState();
    // First move soon after appearing, then every 7–12 s.
    _timer = Timer(Duration(milliseconds: 500 + _hash % 2200), _play);
  }

  void _play() {
    if (!mounted) return;
    if (!(MediaQuery.maybeDisableAnimationsOf(context) ?? false) && TickerMode.valuesOf(context).enabled) {
      _c.forward(from: 0);
    }
    _timer = Timer(Duration(milliseconds: 7000 + _hash % 5000), _play);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (context, child) {
        final t = _c.value;
        if (t == 0 || t == 1) return child!;
        return Stack(
          fit: StackFit.passthrough,
          children: [
            _moved(t, child!),
            // Light sweep from corner to corner.
            Positioned.fill(
              child: IgnorePointer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(widget.shineRadius),
                  child: CustomPaint(painter: _ShinePainter(Curves.easeInOut.transform(t))),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _moved(double t, Widget child) {
    // A decaying wave: strong at the start, settling to rest.
    final decay = 1 - t;
    switch (widget.move) {
      case IconMove.pop:
        final s = 1 + 0.16 * math.sin(math.min(t * 2, 1) * math.pi) * decay;
        return Transform.scale(scale: s, child: child);
      case IconMove.wiggle:
        final a = math.sin(t * math.pi * 6) * 0.22 * decay;
        return Transform.rotate(
          angle: a,
          child: Transform.scale(scale: 1 + 0.06 * decay, child: child),
        );
      case IconMove.heartbeat:
        // Two quick beats: lub-dub.
        double beat(double c) => math.exp(-math.pow((t - c) * 14, 2).toDouble());
        return Transform.scale(scale: 1 + 0.2 * beat(0.18) + 0.14 * beat(0.42), child: child);
      case IconMove.bounce:
        final y = -math.sin(t * math.pi * 3).abs() * 9 * decay;
        return Transform.translate(offset: Offset(0, y), child: child);
      case IconMove.float:
        final y = -math.sin(t * math.pi) * 6;
        return Transform.translate(
          offset: Offset(0, y),
          child: Transform.scale(scale: 1 + 0.05 * math.sin(t * math.pi), child: child),
        );
      case IconMove.spin:
        final a = Curves.easeInOutBack.transform(t) * 2 * math.pi;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.002)
            ..rotateY(a),
          child: child,
        );
    }
  }
}

class _ShinePainter extends CustomPainter {
  _ShinePainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final x = -size.width + t * size.width * 3;
    final rect = Rect.fromLTWH(x - size.width * 0.4, 0, size.width * 0.8, size.height);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-0.5);
    canvas.translate(-size.width / 2, -size.height / 2);
    canvas.drawRect(
      rect.inflate(size.height * 0.4),
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.55),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(rect),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShinePainter old) => old.t != t;
}

/// Shrinks a little while pressed and springs back: feels like a real button.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.scale = 0.92});

  final Widget child;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: Duration(milliseconds: _down ? 90 : 380),
        curve: _down ? Curves.easeOut : Curves.elasticOut,
        child: widget.child,
      ),
    );
  }
}

/// Soft rings spreading out behind a button (used on the SOS button).
class PulseRings extends StatefulWidget {
  const PulseRings({super.key, required this.color, required this.child, this.size = 42});

  final Color color;
  final Widget child;
  final double size;

  @override
  State<PulseRings> createState() => _PulseRingsState();
}

class _PulseRingsState extends State<PulseRings> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) return widget.child;
    return CustomPaint(painter: _RingsPainter(_c, widget.color, widget.size), child: widget.child);
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter(this.anim, this.color, this.base) : super(repaint: anim);
  final Animation<double> anim;
  final Color color;
  final double base;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    for (final shift in [0.0, 0.5]) {
      final t = (anim.value + shift) % 1;
      canvas.drawCircle(
        c,
        base / 2 + t * 12,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2 * (1 - t)
          ..color = color.withValues(alpha: 0.7 * (1 - t)),
      );
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) => false;
}

/// Pops whenever [active] changes: for hearts and toggles.
class PopOnChange extends StatelessWidget {
  const PopOnChange({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(active),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      builder: (context, t, child) {
        final s = active ? 1 + 0.45 * math.sin(t * math.pi) * (1 - t * 0.4) : 1 - 0.2 * math.sin(t * math.pi);
        return Transform.scale(scale: s, child: child);
      },
      child: child,
    );
  }
}
