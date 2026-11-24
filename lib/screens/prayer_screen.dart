import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_compass/flutter_compass.dart';
import 'package:material_ui/material_ui.dart';

import '../data/categories.dart';
import '../l10n/strings.dart';
import '../services/location_service.dart';
import '../services/prayer_service.dart';
import '../theme.dart';
import 'results_screen.dart';

const _green1 = Color(0xFF004D40);
const _green2 = Color(0xFF00897B);
const _gold = Color(0xFFD4A24C);

/// Today's prayer times with a live countdown, a Qibla compass and a
/// shortcut to the nearest mosque.
class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  Timer? _tick;
  StreamSubscription<CompassEvent>? _compass;
  double? _heading;
  bool _noCompass = false;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    final events = FlutterCompass.events;
    if (events == null) {
      _noCompass = true;
    } else {
      _compass = events.listen((e) {
        if (!mounted) return;
        setState(() {
          _heading = e.heading;
          _noCompass = e.heading == null;
        });
      });
    }
  }

  @override
  void dispose() {
    _tick?.cancel();
    _compass?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final here = userLocation.value;
    if (here == null) {
      return Scaffold(
        appBar: AppBar(title: Text(s.prayerTimes)),
        body: Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(s.needLocation))),
      );
    }
    final now = DateTime.now();
    final day = PrayerService.forDay(here.latitude, here.longitude, now);
    final (nextSlot, nextTime) = PrayerService.next(here.latitude, here.longitude, now);
    final left = nextTime.difference(now);
    final qibla = PrayerService.qibla(here.latitude, here.longitude);

    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [_green1, _green2], begin: Alignment.topLeft, end: Alignment.bottomRight),
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
          ),
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 26),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                IconButton(icon: const BackButtonIcon(), color: Colors.white, onPressed: () => Navigator.pop(context)),
                Center(
                  child: Column(children: [
                    const Icon(Icons.mosque_rounded, color: _gold, size: 40),
                    const SizedBox(height: 6),
                    Text(s.nextPrayerIs(s.prayerName(nextSlot)),
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.85), fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(_countdown(left),
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 44, fontWeight: FontWeight.w800, letterSpacing: 2)),
                    Text(s.atTime(s.clock(nextTime)), style: const TextStyle(color: _gold, fontWeight: FontWeight.w700)),
                  ]),
                ),
              ]),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow(_green2)),
            child: Column(children: [
              for (final slot in PrayerSlot.values)
                _row(s, slot, day[slot], highlight: slot == nextSlot, last: slot == PrayerSlot.isha),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), boxShadow: softShadow(_green2)),
            child: Column(children: [
              Row(children: [
                const Icon(Icons.explore_rounded, color: _green2),
                const SizedBox(width: 8),
                Text(s.qiblaDirection, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                const Spacer(),
                Text('${qibla.round()}°', style: const TextStyle(color: _green2, fontWeight: FontWeight.w800)),
              ]),
              const SizedBox(height: 14),
              SizedBox.square(
                dimension: 230,
                child: CustomPaint(painter: _CompassPainter(heading: _heading ?? 0, qibla: qibla)),
              ),
              const SizedBox(height: 10),
              Text(
                _noCompass ? s.noCompass : _aligned(qibla) ? s.facingQibla : s.turnToQibla,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: !_noCompass && _aligned(qibla) ? _green2 : AppColors.muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Material(
            color: _green2,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ResultsScreen(category: categoryById('mosque'))),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.mosque_rounded, color: Colors.white),
                  const SizedBox(width: 8),
                  Text(s.nearestMosques, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }

  bool _aligned(double qibla) {
    final h = _heading;
    if (h == null) return false;
    final diff = ((qibla - h + 540) % 360) - 180;
    return diff.abs() < 6;
  }

  static String _countdown(Duration d) {
    final h = d.inHours, m = d.inMinutes % 60, sec = d.inSeconds % 60;
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(h)}:${two(m)}:${two(sec)}';
  }

  Widget _row(S s, PrayerSlot slot, DateTime time, {required bool highlight, required bool last}) => Container(
        decoration: BoxDecoration(
          color: highlight ? _green2.withValues(alpha: 0.08) : null,
          border: last ? null : Border(bottom: BorderSide(color: Colors.black.withValues(alpha: 0.05))),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(children: [
          Icon(_icon(slot), color: highlight ? _green2 : AppColors.muted, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(s.prayerName(slot),
                style: TextStyle(fontWeight: highlight ? FontWeight.w800 : FontWeight.w600, fontSize: 16)),
          ),
          Text(s.clock(time),
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: highlight ? _green2 : AppColors.ink,
              )),
        ]),
      );

  static IconData _icon(PrayerSlot s) => switch (s) {
        PrayerSlot.fajr => Icons.nights_stay_rounded,
        PrayerSlot.sunrise => Icons.wb_twilight_rounded,
        PrayerSlot.dhuhr => Icons.wb_sunny_rounded,
        PrayerSlot.asr => Icons.sunny_snowing,
        PrayerSlot.maghrib => Icons.wb_twilight_rounded,
        PrayerSlot.isha => Icons.dark_mode_rounded,
      };
}

/// Compass dial that turns with the phone; the gold needle points to the
/// Kaaba.
class _CompassPainter extends CustomPainter {
  _CompassPainter({required this.heading, required this.qibla});

  final double heading;
  final double qibla;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-heading * math.pi / 180);

    canvas.drawCircle(Offset.zero, r, Paint()..color = const Color(0xFFF1F8F6));
    canvas.drawCircle(
      Offset.zero,
      r - 2,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = _green2.withValues(alpha: 0.4),
    );
    for (var deg = 0; deg < 360; deg += 15) {
      final major = deg % 90 == 0;
      final a = deg * math.pi / 180;
      final p1 = Offset(math.sin(a), -math.cos(a)) * (r - 6);
      final p2 = Offset(math.sin(a), -math.cos(a)) * (r - (major ? 22 : 14));
      canvas.drawLine(p1, p2, Paint()
        ..color = major ? _green1 : _green2.withValues(alpha: 0.4)
        ..strokeWidth = major ? 3 : 1.5);
    }
    // North marker.
    final tp = TextPainter(
      text: const TextSpan(text: 'N', style: TextStyle(color: Color(0xFFD32F2F), fontWeight: FontWeight.w900, fontSize: 18)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(-tp.width / 2, -r + 26));

    // Qibla needle.
    canvas.rotate(qibla * math.pi / 180);
    final needle = Path()
      ..moveTo(0, -r + 34)
      ..lineTo(12, 0)
      ..lineTo(0, 14)
      ..lineTo(-12, 0)
      ..close();
    canvas.drawPath(needle, Paint()..color = _gold);
    // Kaaba marker at the needle tip.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -r + 22), width: 20, height: 20), const Radius.circular(3)),
      Paint()..color = const Color(0xFF212121),
    );
    canvas.drawRect(Rect.fromCenter(center: Offset(0, -r + 17), width: 20, height: 3), Paint()..color = _gold);
    canvas.restore();
    canvas.drawCircle(c, 8, Paint()..color = _green1);
  }

  @override
  bool shouldRepaint(_CompassPainter old) => old.heading != heading || old.qibla != qibla;
}
