import 'dart:async';
import 'dart:math' as math;

import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../models/place.dart' show distanceMeters;
import '../services/location_service.dart';
import '../services/weather_service.dart';
import '../theme.dart';
import '../widgets/cloud_bubble.dart';
import '../widgets/live_sky.dart';
import '../widgets/motion.dart' show PressScale;
import '../widgets/ui.dart' show AppearIn;

/// Live weather for the user's exact GPS point (and the name of their city
/// and area), refreshed every 10 minutes while open and by pulling down.
class WeatherScreen extends StatefulWidget {
  const WeatherScreen({super.key});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  Weather? _weather;
  String? _city;
  bool _loading = true;
  bool _failed = false;
  bool _noLocation = false;
  LatLng? _shown;
  double? _accuracy;
  Timer? _timer;

  // The cloud bubble shown after tapping the sky, an hour or a day.
  final _stackKey = GlobalKey();
  (Offset, BubbleInfo, int, bool)? _bubble;
  Timer? _bubbleTimer;
  int _bubbleId = 0;
  bool _bubbleLeaving = false;

  void _showBubble(Rect icon, BubbleInfo info) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    _bubbleTimer?.cancel();
    final topLeft = box.globalToLocal(icon.topLeft);
    final r = topLeft & icon.size;
    // Above the icon when there is room, otherwise below it.
    final above = r.top > 300 + MediaQuery.paddingOf(context).top;
    setState(() {
      _bubble = (above ? r.topCenter : r.bottomCenter, info, ++_bubbleId, above);
      _bubbleLeaving = false;
    });
    // Shown for 3 seconds: the last 0.4 s it floats up and fades away.
    _bubbleTimer = Timer(const Duration(milliseconds: 2600), _hideBubble);
  }

  void _hideBubble() {
    _bubbleTimer?.cancel();
    if (!mounted || _bubble == null || _bubbleLeaving) return;
    final id = _bubbleId;
    setState(() => _bubbleLeaving = true);
    _bubbleTimer = Timer(const Duration(milliseconds: 400), () {
      if (mounted && _bubbleId == id) {
        setState(() {
          _bubble = null;
          _bubbleLeaving = false;
        });
      }
    });
  }

  /// The weather right now, for the bubble on the sky.
  BubbleInfo _nowInfo(S s, Weather w) {
    final today = w.days.isNotEmpty ? w.days.first : null;
    return BubbleInfo(
      icon: weatherIcon(w.code, day: w.isDay),
      iconColor: weatherIconColor(w.code, day: w.isDay),
      title: '${s.weatherText(w.code)} · ${_deg(w.temp)}',
      lines: [
        '${s.feelsLike} ${_deg(w.feelsLike)}',
        '💧 ${s.humidity} ${w.humidity}%   💨 ${s.kmh(w.windKmh)}',
        if (today != null) '☔ ${s.rainChance} ${today.rainChance}%',
        ?s.weatherTip(code: w.code, temp: w.temp, uv: w.uv, wind: w.windKmh),
      ],
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    _timer = Timer.periodic(const Duration(minutes: 10), (_) => _load(quiet: true));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bubbleTimer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool quiet = false}) async {
    if (!quiet) {
      setState(() {
        _loading = _weather == null;
        _failed = false;
        _noLocation = false;
      });
    }
    // Show something at once from the quick fix, then wait for a precise GPS
    // fix and reload if the user is really somewhere else.
    final quick = (await LocationService().locate()).point ?? userLocation.value;
    if (!mounted) return;
    if (quick == null) {
      setState(() {
        _loading = false;
        _noLocation = true;
      });
      return;
    }
    if (_weather == null) await _fetch(quick, null);
    final fix = await LocationService().precise();
    if (!mounted || fix == null) return;
    final (point, accuracy) = fix;
    final moved = _shown == null
        ? double.infinity
        : distanceMeters(_shown!.latitude, _shown!.longitude, point.latitude, point.longitude);
    if (moved > 150 || quiet || _weather == null) {
      await _fetch(point, accuracy);
    } else {
      setState(() => _accuracy = accuracy);
    }
  }

  Future<void> _fetch(LatLng here, double? accuracy) async {
    final services = AppServices.of(context);
    final ar = S.of(context).ar;
    try {
      final (w, city) = await (
        services.weather.forecast(here.latitude, here.longitude),
        services.places.cityAt(here.latitude, here.longitude, arabic: ar),
      ).wait;
      if (!mounted) return;
      setState(() {
        _weather = w;
        _city = city;
        _shown = here;
        _accuracy = accuracy;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _failed = _weather == null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final w = _weather;
    return Scaffold(
      body: LiveSky(
        colors: w == null
            ? const [Color(0xFF4A0D1F), Color(0xFF800020), Color(0xFFA8324A)]
            : skyColors(skyFor(w.code), w.isDay),
        sky: w == null ? null : skyFor(w.code),
        day: w?.isDay ?? true,
        child: Stack(
          key: _stackKey,
          children: [
            NotificationListener<ScrollStartNotification>(
              onNotification: (_) {
                _hideBubble();
                return false;
              },
              child: RefreshIndicator(
                color: AppColors.violet,
                onRefresh: () => _load(quiet: true),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverToBoxAdapter(
                      child: _Hero(
                        weather: w,
                        city: _city,
                        loading: _loading,
                        accuracy: _accuracy,
                        onSkyTap: w == null ? null : (r) => _showBubble(r, _nowInfo(s, w)),
                      ),
                    ),
                    if (_noLocation)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _Message(
                          icon: Icons.location_off_rounded,
                          text: s.needLocation,
                          action: s.locationSettings,
                          onTap: () async {
                            await LocationService().openLocationSettings();
                          },
                          onRetry: _load,
                        ),
                      )
                    else if (_failed)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _Message(
                          icon: Icons.cloud_off_rounded,
                          text: s.weatherFailed,
                          action: s.retry,
                          onTap: _load,
                        ),
                      )
                    else if (w != null)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                        sliver: SliverList.list(
                          children: [
                            if (s.weatherTip(code: w.code, temp: w.temp, uv: w.uv, wind: w.windKmh) case final tip?)
                              AppearIn(
                                index: 0,
                                child: _TipCard(text: tip, sky: skyFor(w.code)),
                              ),
                            AppearIn(
                              index: 1,
                              child: _HourlyCard(weather: w, onTap: _showBubble),
                            ),
                            const SizedBox(height: 14),
                            AppearIn(index: 2, child: _DetailsGrid(weather: w)),
                            const SizedBox(height: 14),
                            AppearIn(
                              index: 3,
                              child: _DailyCard(weather: w, onTap: _showBubble),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              '${s.weatherSource}\n${s.updatedAt(w.fetched)}',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: Colors.white.withValues(alpha: 0.85), height: 1.6),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (_bubble case (final at, final info, final id, final above))
              Positioned.fill(
                child: CustomSingleChildLayout(
                  delegate: _BubbleLayout(at, above, MediaQuery.paddingOf(context).top),
                  child: _BubbleIn(
                    key: ValueKey(id),
                    leaving: _bubbleLeaving,
                    child: Builder(
                      builder: (context) {
                        final size = MediaQuery.sizeOf(context);
                        // Puffs point at the tapped spot.
                        final left = (at.dx - CloudBubble.width / 2).clamp(12.0, size.width - CloudBubble.width - 12);
                        return CloudBubble(
                          info: info,
                          tailUp: !above,
                          tailX: (at.dx - left) / CloudBubble.width,
                          onTap: _hideBubble,
                        );
                      },
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Puts the bubble just above the tapped spot (or below it near the top),
/// kept inside the screen.
class _BubbleLayout extends SingleChildLayoutDelegate {
  _BubbleLayout(this.at, this.above, this.topInset);
  final Offset at;
  final bool above;
  final double topInset;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final x = (at.dx - child.width / 2).clamp(12.0, size.width - child.width - 12);
    final y = above ? at.dy - child.height + 6 : at.dy - 6;
    return Offset(x, y.clamp(topInset + 4, size.height - child.height - 8));
  }

  @override
  bool shouldRelayout(_BubbleLayout old) => old.at != at || old.above != above;
}

/// Pops the bubble in like a puff of cloud, lets it bob gently, then floats
/// it up and fades it away when [leaving].
class _BubbleIn extends StatefulWidget {
  const _BubbleIn({super.key, required this.child, required this.leaving});
  final Widget child;
  final bool leaving;

  @override
  State<_BubbleIn> createState() => _BubbleInState();
}

class _BubbleInState extends State<_BubbleIn> with SingleTickerProviderStateMixin {
  late final _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))
    ..repeat(reverse: true);

  @override
  void dispose() {
    _bob.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: widget.leaving ? 0 : 1,
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeIn,
      child: AnimatedSlide(
        offset: widget.leaving ? const Offset(0, -0.12) : Offset.zero,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeIn,
        child: AnimatedScale(
          scale: widget.leaving ? 0.85 : 1,
          duration: const Duration(milliseconds: 380),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 650),
            curve: Curves.elasticOut,
            builder: (context, t, child) => Opacity(
              opacity: t.clamp(0.0, 1.0),
              child: Transform.scale(scale: 0.5 + 0.5 * t, child: child),
            ),
            child: AnimatedBuilder(
              animation: _bob,
              builder: (context, child) =>
                  Transform.translate(offset: Offset(0, -3 * Curves.easeInOut.transform(_bob.value)), child: child),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A weather icon you can tap: springs when pressed and opens the cloud
/// bubble pointing at it. [ring] adds a soft circle so it looks tappable.
class _TapIcon extends StatelessWidget {
  const _TapIcon({required this.onTap, required this.child, this.ring = true, this.onDark = false});
  final bool onDark;
  final void Function(Rect icon)? onTap;
  final Widget child;
  final bool ring;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap == null
            ? null
            : () {
                final box = context.findRenderObject() as RenderBox?;
                if (box == null) return;
                onTap!(box.localToGlobal(Offset.zero) & box.size);
              },
        child: PressScale(
          scale: 0.82,
          child: ring
              ? Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: onDark ? 0.16 : 0.55),
                    border: Border.all(
                      color: (onDark ? Colors.white : const Color(0xFF90B4E8)).withValues(alpha: 0.55),
                      width: 1.2,
                    ),
                    boxShadow: [BoxShadow(color: const Color(0xFF5C8DD6).withValues(alpha: 0.18), blurRadius: 6)],
                  ),
                  child: child,
                )
              : child,
        ),
      ),
    );
  }
}

/// Colours for each kind of sky, by day and night.
List<Color> skyColors(Sky sky, bool day) {
  if (!day) {
    return switch (sky) {
      Sky.clear || Sky.partly => const [Color(0xFF0F1033), Color(0xFF2B1F5C), Color(0xFF4A2A6E)],
      Sky.storm => const [Color(0xFF0D0D1A), Color(0xFF2A2440), Color(0xFF3F2F4F)],
      _ => const [Color(0xFF1B1F2E), Color(0xFF353A52), Color(0xFF4F4A63)],
    };
  }
  return switch (sky) {
    Sky.clear => const [Color(0xFF1E88E5), Color(0xFF42A5F5), Color(0xFFFFB74D)],
    Sky.partly => const [Color(0xFF3B7DD8), Color(0xFF6FA8E8), Color(0xFFB8D4F0)],
    Sky.cloudy => const [Color(0xFF5E6E85), Color(0xFF8394AB), Color(0xFFB4C0CF)],
    Sky.fog => const [Color(0xFF7D8590), Color(0xFFA2A9B2), Color(0xFFC9CED4)],
    Sky.drizzle || Sky.rain => const [Color(0xFF34495E), Color(0xFF4F6D8A), Color(0xFF7896B0)],
    Sky.snow => const [Color(0xFF6C8EB5), Color(0xFF9DB8D6), Color(0xFFDCE8F5)],
    Sky.storm => const [Color(0xFF232836), Color(0xFF3E4559), Color(0xFF5E5A73)],
  };
}

IconData weatherIcon(int code, {bool day = true}) => switch (skyFor(code)) {
  Sky.clear => day ? Icons.wb_sunny_rounded : Icons.nightlight_round,
  Sky.partly => day ? Icons.wb_cloudy_rounded : Icons.nights_stay_rounded,
  Sky.cloudy => Icons.cloud_rounded,
  Sky.fog => Icons.foggy,
  Sky.drizzle => Icons.grain_rounded,
  Sky.rain => Icons.umbrella_rounded,
  Sky.snow => Icons.ac_unit_rounded,
  Sky.storm => Icons.thunderstorm_rounded,
};

Color weatherIconColor(int code, {bool day = true}) => switch (skyFor(code)) {
  Sky.clear => day ? const Color(0xFFFFA000) : const Color(0xFF7E57C2),
  Sky.partly => day ? const Color(0xFFF9A825) : const Color(0xFF7E57C2),
  Sky.cloudy || Sky.fog => const Color(0xFF78909C),
  Sky.drizzle || Sky.rain => const Color(0xFF1E88E5),
  Sky.snow => const Color(0xFF4FC3F7),
  Sky.storm => const Color(0xFF5E35B1),
};

String _deg(double t) => '${t.round()}°';

class _Hero extends StatelessWidget {
  const _Hero({required this.weather, required this.city, required this.loading, this.accuracy, this.onSkyTap});

  final Weather? weather;
  final void Function(Rect icon)? onSkyTap;
  final double? accuracy;
  final String? city;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final w = weather;
    final today = w?.days.isNotEmpty == true ? w!.days.first : null;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const BackButton(color: Colors.white),
                Text(
                  s.weather,
                  style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 12),
              child: Row(
                children: [
                  const Icon(Icons.location_on_rounded, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      city ?? s.yourLocation,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.95), fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        accuracy == null
                            ? const SizedBox(
                                width: 10,
                                height: 10,
                                child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white),
                              )
                            : const Icon(Icons.gps_fixed_rounded, color: Colors.white, size: 13),
                        const SizedBox(width: 4),
                        Text(
                          accuracy == null ? s.gpsFixing : s.gpsAccuracy(accuracy!),
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (w == null)
              SizedBox(
                height: 150,
                child: Center(
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Icon(Icons.cloud_queue_rounded, color: Colors.white54, size: 72),
                ),
              )
            else
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _deg(w.temp),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 84,
                              fontWeight: FontWeight.w300,
                              height: 1.05,
                            ),
                          ),
                          Text(
                            s.weatherText(w.code),
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${s.feelsLike} ${_deg(w.feelsLike)}',
                            style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w600),
                          ),
                          if (today != null)
                            Text(
                              '↑ ${_deg(today.max)}    ↓ ${_deg(today.min)}',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(color: Colors.white.withValues(alpha: 0.9), fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                    ),
                    _TapIcon(
                      ring: false,
                      onTap: onSkyTap,
                      child: _SunMoon(code: w.code, day: w.isDay),
                    ),
                  ],
                ),
              ),
            if (w != null)
              Padding(
                padding: const EdgeInsetsDirectional.only(start: 12, top: 10),
                child: Row(
                  children: [
                    Icon(Icons.touch_app_rounded, color: Colors.white.withValues(alpha: 0.75), size: 16),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        s.tapSkyHint,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The big weather picture: a glowing sun with turning rays or a moon with a
/// soft halo, drawn right behind the icon so it never covers any text.
class _SunMoon extends StatefulWidget {
  const _SunMoon({required this.code, required this.day});
  final int code;
  final bool day;

  @override
  State<_SunMoon> createState() => _SunMoonState();
}

class _SunMoonState extends State<_SunMoon> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sky = skyFor(widget.code);
    final bright = sky == Sky.clear || sky == Sky.partly;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.6, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: Curves.easeOutBack,
      builder: (context, t, child) => Transform.scale(scale: t, child: child),
      child: SizedBox(
        width: 132,
        height: 132,
        child: CustomPaint(
          painter: _HaloPainter(_c, sun: widget.day && bright, moon: !widget.day && bright),
          child: Center(
            child: Icon(weatherIcon(widget.code, day: widget.day), color: Colors.white, size: 76),
          ),
        ),
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  _HaloPainter(this.clock, {required this.sun, required this.moon}) : super(repaint: clock);
  final Animation<double> clock;
  final bool sun;
  final bool moon;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final glow = sun ? const Color(0xFFFFE082) : Colors.white;
    final pulse = 1 + 0.06 * math.sin(clock.value * 2 * math.pi * 6);
    canvas.drawCircle(
      c,
      r * pulse,
      Paint()
        ..shader = RadialGradient(
          colors: [
            glow.withValues(alpha: sun ? 0.55 : (moon ? 0.32 : 0.22)),
            glow.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: c, radius: r * pulse)),
    );
    if (sun) {
      final rays = Paint()
        ..color = const Color(0xFFFFF3C4).withValues(alpha: 0.5)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final turn = clock.value * 2 * math.pi;
      for (var i = 0; i < 12; i++) {
        final a = turn + i * math.pi / 6;
        final d = Offset(math.cos(a), math.sin(a));
        canvas.drawLine(c + d * (r * 0.66), c + d * (r * (i.isEven ? 0.92 : 0.82)), rays);
      }
    }
  }

  @override
  bool shouldRepaint(_HaloPainter old) => old.sun != sun || old.moon != moon;
}

class _Card extends StatelessWidget {
  const _Card({required this.child, this.title});
  final Widget child;
  final String? title;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.93),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(color: AppColors.violet.withValues(alpha: 0.07), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(
              title!,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: AppColors.ink),
            ),
            const SizedBox(height: 12),
          ],
          child,
        ],
      ),
    );
  }
}

class _TipCard extends StatelessWidget {
  const _TipCard({required this.text, required this.sky});
  final String text;
  final Sky sky;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF4E0),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFFFCC80)),
        ),
        child: Row(
          children: [
            const Icon(Icons.tips_and_updates_rounded, color: Color(0xFFEF6C00)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF5D3A00)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HourlyCard extends StatelessWidget {
  const _HourlyCard({required this.weather, required this.onTap});
  final Weather weather;
  final void Function(Rect icon, BubbleInfo info) onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final hours = weather.hours;
    return _Card(
      title: s.next24h,
      child: SizedBox(
        height: 118,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: hours.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (context, i) {
            final h = hours[i];
            final first = i == 0;
            return Container(
              width: 62,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: first ? AppColors.violet : AppColors.background,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    first ? s.now : s.hourLabel(h.time),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: first ? Colors.white : AppColors.muted,
                    ),
                  ),
                  _TapIcon(
                    onDark: first,
                    onTap: (r) => onTap(
                      r,
                      BubbleInfo(
                        icon: weatherIcon(h.code, day: h.isDay),
                        iconColor: weatherIconColor(h.code, day: h.isDay),
                        title: '${first ? s.now : s.hourLabel(h.time)} · ${s.weatherText(h.code)}',
                        lines: ['🌡 ${_deg(h.temp)}', '☔ ${s.rainChance} ${h.rainChance}%'],
                      ),
                    ),
                    child: Icon(
                      weatherIcon(h.code, day: h.isDay),
                      color: first ? Colors.white : weatherIconColor(h.code, day: h.isDay),
                      size: 26,
                    ),
                  ),
                  Text(
                    _deg(h.temp),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      color: first ? Colors.white : AppColors.ink,
                    ),
                  ),
                  Text(
                    h.rainChance >= 10 ? '💧${h.rainChance}%' : ' ',
                    style: TextStyle(fontSize: 11, color: first ? Colors.white70 : const Color(0xFF1E88E5)),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _DetailsGrid extends StatelessWidget {
  const _DetailsGrid({required this.weather});
  final Weather weather;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final w = weather;
    final today = w.days.isNotEmpty ? w.days.first : null;
    final items = [
      (Icons.water_drop_rounded, const Color(0xFF1E88E5), s.humidity, '${w.humidity}%'),
      (Icons.air_rounded, const Color(0xFF00897B), s.wind, '${s.kmh(w.windKmh)}\n${s.windFrom(w.windDir)}'),
      (Icons.wb_sunny_outlined, const Color(0xFFF57C00), s.uvIndex, '${w.uv.toStringAsFixed(0)} · ${s.uvLevel(w.uv)}'),
      (
        Icons.umbrella_rounded,
        const Color(0xFF3949AB),
        s.rainChance,
        today == null ? '—' : '${today.rainChance}%${w.precipitation > 0 ? '\n${s.mm(w.precipitation)}' : ''}',
      ),
      if (today?.sunrise case final t?) (Icons.wb_twilight_rounded, const Color(0xFFFFA000), s.sunrise, s.clock(t)),
      if (today?.sunset case final t?) (Icons.nights_stay_rounded, const Color(0xFF6A1B9A), s.sunset, s.clock(t)),
    ];
    return LayoutBuilder(
      builder: (context, c) {
        final width = (c.maxWidth - 12) / 2;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final (icon, color, label, value) in items)
              Container(
                width: width,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.93),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.6)),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                          Text(
                            value,
                            style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.3),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DailyCard extends StatelessWidget {
  const _DailyCard({required this.weather, required this.onTap});
  final Weather weather;
  final void Function(Rect icon, BubbleInfo info) onTap;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final days = weather.days;
    if (days.isEmpty) return const SizedBox.shrink();
    final lo = days.map((d) => d.min).reduce((a, b) => a < b ? a : b);
    final hi = days.map((d) => d.max).reduce((a, b) => a > b ? a : b);
    final span = (hi - lo).abs() < 1 ? 1.0 : hi - lo;
    return _Card(
      title: s.next7days,
      child: Column(
        children: [
          for (var i = 0; i < days.length; i++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  SizedBox(
                    width: 78,
                    child: Text(
                      i == 0 ? s.today : (i == 1 ? s.tomorrow : s.weekday(days[i].date)),
                      style: TextStyle(fontWeight: i == 0 ? FontWeight.w800 : FontWeight.w600, color: AppColors.ink),
                    ),
                  ),
                  _TapIcon(
                    onTap: (r) => onTap(
                      r,
                      BubbleInfo(
                        icon: weatherIcon(days[i].code),
                        iconColor: weatherIconColor(days[i].code),
                        title:
                            '${i == 0 ? s.today : (i == 1 ? s.tomorrow : s.weekday(days[i].date))} · ${s.weatherText(days[i].code)}',
                        lines: [
                          '↑ ${_deg(days[i].max)}   ↓ ${_deg(days[i].min)}',
                          '☔ ${s.rainChance} ${days[i].rainChance}%',
                          '☀ ${s.uvIndex}: ${s.uvLevel(days[i].uvMax)}',
                          if (days[i].sunrise != null && days[i].sunset != null)
                            '🌅 ${s.clock(days[i].sunrise!)}   🌇 ${s.clock(days[i].sunset!)}',
                        ],
                      ),
                    ),
                    child: Icon(weatherIcon(days[i].code), color: weatherIconColor(days[i].code), size: 24),
                  ),
                  SizedBox(
                    width: 42,
                    child: Text(
                      days[i].rainChance >= 10 ? '${days[i].rainChance}%' : '',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF1E88E5), fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    _deg(days[i].min),
                    style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final start = (days[i].min - lo) / span * c.maxWidth;
                        final width = ((days[i].max - days[i].min) / span * c.maxWidth).clamp(8.0, c.maxWidth);
                        return Container(
                          height: 7,
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Stack(
                            children: [
                              PositionedDirectional(
                                start: start.clamp(0.0, c.maxWidth - width),
                                width: width,
                                top: 0,
                                bottom: 0,
                                child: Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4),
                                    gradient: const LinearGradient(
                                      colors: [Color(0xFF42A5F5), Color(0xFFFFB300), Color(0xFFE53935)],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _deg(days[i].max),
                    style: const TextStyle(color: AppColors.ink, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.icon, required this.text, required this.action, required this.onTap, this.onRetry});

  final IconData icon;
  final String text;
  final String action;
  final VoidCallback onTap;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: AppColors.violet.withValues(alpha: 0.5)),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: onTap, child: Text(action)),
          if (onRetry != null) TextButton(onPressed: onRetry, child: Text(s.retry)),
        ],
      ),
    );
  }
}
