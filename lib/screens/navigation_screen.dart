import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/strings.dart';
import '../main.dart';
import '../models/place.dart';
import '../services/location_service.dart';
import '../services/places_service.dart' show PlacesApiException;
import '../services/routes_service.dart';
import '../theme.dart';
import '../widgets/app_map.dart';
import '../widgets/ui.dart';
import 'results_screen.dart' show MyLocationDot;

/// Shows the route to a place and guides the user step by step.
class NavigationScreen extends StatefulWidget {
  const NavigationScreen({super.key, required this.place});

  final Place place;

  @override
  State<NavigationScreen> createState() => _NavigationScreenState();
}

class _NavigationScreenState extends State<NavigationScreen> {
  final _location = LocationService();
  final _map = MapController();
  bool _mapReady = false;
  StreamSubscription<Position>? _tracking;

  TravelMode _mode = TravelMode.drive;
  RouteInfo? _route;
  String? _error;
  bool _loading = true;
  bool _guiding = false;
  bool _arrived = false;
  int _step = 0;
  LatLng? _me;
  double _heading = 0;

  LatLng get _dest => LatLng(widget.place.lat, widget.place.lng);

  @override
  void initState() {
    super.initState();
    _me = userLocation.value;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadRoute());
  }

  @override
  void dispose() {
    _tracking?.cancel();
    super.dispose();
  }

  Future<void> _loadRoute() async {
    final routes = AppServices.of(context).routes;
    setState(() {
      _loading = true;
      _error = null;
    });
    var from = _me;
    if (from == null) {
      from = (await _location.locate()).point;
      _me = from;
    }
    if (!mounted) return;
    if (from == null) {
      setState(() {
        _loading = false;
        _error = S.of(context).needLocation;
      });
      return;
    }
    try {
      final r = await routes.route(from: from, to: _dest, mode: _mode);
      if (!mounted) return;
      setState(() {
        _route = r;
        _step = 0;
        _loading = false;
      });
      if (_guiding) {
        _follow(from);
      } else {
        _fitRoute();
      }
    } on PlacesApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = S.of(context).friendlyError(
            network: e.isNetwork, keyProblem: e.isKeyProblem, rateLimited: e.isRateLimited);
      });
    }
  }

  void _fitRoute() {
    if (!_mapReady) return;
    _map.rotate(0);
    final fit = fitPoints(
      [...?_route?.points, ?_me, _dest],
      const EdgeInsets.fromLTRB(50, 150, 50, 240),
    );
    if (fit != null) _map.fitCamera(fit);
  }

  void _startGuiding() {
    setState(() => _guiding = true);
    _tracking?.cancel();
    _tracking = _location.track().listen(_onPosition);
    if (_me != null) _follow(_me!);
  }

  void _stopGuiding() {
    _tracking?.cancel();
    setState(() => _guiding = false);
    _fitRoute();
  }

  void _onPosition(Position pos) {
    final here = LatLng(pos.latitude, pos.longitude);
    userLocation.value = here;
    final route = _route;
    var step = _step;
    if (route != null) {
      // Move on once the user is close to the end of the current step.
      while (step < route.steps.length - 1 &&
          distanceMeters(here.latitude, here.longitude, route.steps[step].end.latitude,
                  route.steps[step].end.longitude) <
              25) {
        step++;
      }
    }
    final arrived = distanceMeters(here.latitude, here.longitude, _dest.latitude, _dest.longitude) < 30;
    setState(() {
      _me = here;
      if (pos.speed > 1) _heading = pos.heading;
      _step = step;
      _arrived = arrived;
    });
    _follow(here);

    // Took a wrong turn? Work out a new route from here.
    final now = DateTime.now();
    if (route != null &&
        !arrived &&
        !_loading &&
        now.difference(_lastReroute) > const Duration(seconds: 15) &&
        distanceToRoute(here, route.points) > 60) {
      _lastReroute = now;
      _loadRoute();
    }
  }

  DateTime _lastReroute = DateTime.fromMillisecondsSinceEpoch(0);

  /// Keeps the user in view with the direction of travel pointing up.
  void _follow(LatLng here) {
    if (!_mapReady) return;
    _map.moveAndRotate(here, 17.5, -_heading);
  }

  /// Meters left: to the end of the current step, plus the steps after it.
  double? get _remaining {
    final route = _route, me = _me;
    if (route == null) return null;
    if (me == null || route.steps.isEmpty) return route.distanceMeters.toDouble();
    final cur = route.steps[_step];
    var rest = distanceMeters(me.latitude, me.longitude, cur.end.latitude, cur.end.longitude);
    for (var i = _step + 1; i < route.steps.length; i++) {
      rest += route.steps[i].distanceMeters;
    }
    return rest;
  }

  Duration? get _timeLeft {
    final route = _route, left = _remaining;
    if (route == null || left == null || route.distanceMeters == 0) return route?.duration;
    return route.duration * (left / route.distanceMeters).clamp(0.0, 1.0);
  }

  Future<void> _openGoogleMapsNavigation() {
    final mode = _mode == TravelMode.drive ? 'driving' : 'walking';
    return launchUrl(
      Uri.parse('https://www.google.com/maps/dir/?api=1&destination=${_dest.latitude},${_dest.longitude}'
          '&travelmode=$mode&dir_action=navigate'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final route = _route;
    final me = _me;
    return Scaffold(
      body: Stack(children: [
        AppMap(
          controller: _map,
          center: me ?? _dest,
          onReady: () {
            _mapReady = true;
            _fitRoute();
          },
          layers: [
            if (route != null)
              PolylineLayer(polylines: [
                Polyline(
                  points: route.points,
                  color: AppColors.violet,
                  strokeWidth: 7,
                  borderColor: const Color(0xFF3B1E9E),
                  borderStrokeWidth: 2.5,
                  pattern: _mode == TravelMode.walk
                      ? const StrokePattern.dotted(spacingFactor: 1.6)
                      : const StrokePattern.solid(),
                ),
              ]),
            MarkerLayer(markers: [
              Marker(
                point: _dest,
                width: 52,
                height: 52,
                child: PlacePin(category: widget.place.category, selected: true),
              ),
              if (me != null)
                Marker(
                  point: me,
                  width: _guiding ? 34 : 24,
                  height: _guiding ? 34 : 24,
                  child: _guiding ? const _HeadingArrow() : const MyLocationDot(),
                ),
            ]),
          ],
        ),
        SafeArea(child: _topCard(s)),
        Positioned(left: 0, right: 0, bottom: 0, child: _bottomPanel(s)),
      ]),
    );
  }

  Widget _topCard(S s) {
    final route = _route;
    final step = route != null && route.steps.isNotEmpty ? route.steps[_step] : null;
    final text = _arrived
        ? s.arrived
        : _loading
            ? (_guiding ? s.rerouting : s.calculating)
            : _error != null
                ? s.routeFailed
                : (step != null && step.instruction(s.ar).isNotEmpty)
                    ? step.instruction(s.ar)
                    : s.headTo;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Material(
          color: Colors.white,
          shape: const CircleBorder(),
          elevation: 3,
          child: IconButton(icon: const BackButtonIcon(), onPressed: () => Navigator.pop(context)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: _arrived
                  ? const LinearGradient(colors: [AppColors.openGreen, Color(0xFF34D399)])
                  : AppColors.brandGradient,
              borderRadius: BorderRadius.circular(22),
              boxShadow: softShadow(AppColors.violet),
            ),
            child: Row(children: [
              Icon(_arrived ? Icons.flag_rounded : maneuverIcon(step?.type ?? ''), color: Colors.white, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  if (step != null && !_arrived && _me != null)
                    Text(
                      s.distance(distanceMeters(_me!.latitude, _me!.longitude, step.end.latitude, step.end.longitude)),
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
                    ),
                  Text(text,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w600)),
                ]),
              ),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _bottomPanel(S s) {
    final left = _remaining, time = _timeLeft;
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [BoxShadow(color: Color(0x22000000), blurRadius: 20)],
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(widget.place.title(s.ar),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                  const SizedBox(height: 2),
                  if (time != null && left != null)
                    Text.rich(TextSpan(children: [
                      TextSpan(
                        text: s.duration(time),
                        style: const TextStyle(color: AppColors.openGreen, fontWeight: FontWeight.w800, fontSize: 20),
                      ),
                      TextSpan(
                        text: '  ·  ${s.distance(left)}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 15),
                      ),
                    ]))
                  else if (_error != null)
                    Text(_error!, maxLines: 2, style: const TextStyle(color: AppColors.closedRed, fontSize: 12)),
                ]),
              ),
              _modeToggle(s),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: _guiding
                    ? OutlinedButton.icon(
                        onPressed: _stopGuiding,
                        icon: const Icon(Icons.close_rounded),
                        label: Text(s.stop),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                      )
                    : _startButton(s),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: s.voiceInGoogleMaps,
                child: Material(
                  color: AppColors.orange.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: _openGoogleMapsNavigation,
                    child: const SizedBox(
                      width: 56,
                      height: 52,
                      child: Icon(Icons.record_voice_over_rounded, color: AppColors.orange),
                    ),
                  ),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Widget _startButton(S s) {
    final enabled = _route != null && !_loading;
    final retry = _error != null;
    return Opacity(
      opacity: enabled || retry ? 1 : 0.5,
      child: Container(
        height: 52,
        decoration: BoxDecoration(
          gradient: AppColors.actionGradient,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: enabled ? _startGuiding : (retry ? _loadRoute : null),
            child: Center(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(retry ? Icons.refresh_rounded : Icons.navigation_rounded, color: Colors.white),
                const SizedBox(width: 8),
                Text(retry ? s.retry : s.start,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeToggle(S s) {
    Widget seg(TravelMode m, IconData icon, String label) {
      final on = _mode == m;
      return GestureDetector(
        onTap: () {
          if (on) return;
          setState(() => _mode = m);
          _loadRoute();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color: on ? AppColors.violet : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(children: [
            Icon(icon, size: 18, color: on ? Colors.white : AppColors.muted),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(color: on ? Colors.white : AppColors.muted, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(16)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg(TravelMode.drive, Icons.directions_car_rounded, s.drive),
        seg(TravelMode.walk, Icons.directions_walk_rounded, s.walk),
      ]),
    );
  }
}

/// User marker while guiding: an arrow pointing up (the map turns instead).
class _HeadingArrow extends StatelessWidget {
  const _HeadingArrow();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF1E88E5),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Color(0x661E88E5), blurRadius: 10, spreadRadius: 4)],
      ),
      child: const Icon(Icons.navigation_rounded, color: Colors.white, size: 18),
    );
  }
}

/// Shortest distance in meters from [p] to the route line [points].
double distanceToRoute(LatLng p, List<LatLng> points) {
  if (points.isEmpty) return double.infinity;
  if (points.length == 1) {
    return distanceMeters(p.latitude, p.longitude, points.first.latitude, points.first.longitude);
  }
  // Flat projection around p: plenty accurate over a few hundred meters.
  const mPerDeg = 111320.0;
  final kx = mPerDeg * math.cos(p.latitude * math.pi / 180);
  (double, double) xy(LatLng q) => ((q.longitude - p.longitude) * kx, (q.latitude - p.latitude) * mPerDeg);
  var best = double.infinity;
  for (var i = 0; i < points.length - 1; i++) {
    final (ax, ay) = xy(points[i]);
    final (bx, by) = xy(points[i + 1]);
    final dx = bx - ax, dy = by - ay;
    final len2 = dx * dx + dy * dy;
    final t = len2 == 0 ? 0.0 : (-(ax * dx + ay * dy) / len2).clamp(0.0, 1.0);
    final cx = ax + t * dx, cy = ay + t * dy;
    final d = math.sqrt(cx * cx + cy * cy);
    if (d < best) best = d;
  }
  return best;
}

/// Icon for a Geoapify maneuver type.
IconData maneuverIcon(String type) {
  final t = type.toLowerCase();
  final right = t.contains('right');
  if (t.startsWith('destination')) return Icons.flag_rounded;
  if (t.startsWith('start')) return Icons.navigation_rounded;
  if (t.contains('roundabout')) return right ? Icons.roundabout_right_rounded : Icons.roundabout_left_rounded;
  if (t.contains('uturn')) return right ? Icons.u_turn_right_rounded : Icons.u_turn_left_rounded;
  if (t.startsWith('sharp')) return right ? Icons.turn_sharp_right_rounded : Icons.turn_sharp_left_rounded;
  if (t.startsWith('slight')) return right ? Icons.turn_slight_right_rounded : Icons.turn_slight_left_rounded;
  if (t.startsWith('ramp') || t.startsWith('exit')) return right ? Icons.ramp_right_rounded : Icons.ramp_left_rounded;
  if (t.startsWith('stay') || t.startsWith('keep')) {
    if (t.contains('straight')) return Icons.straight_rounded;
    return right ? Icons.fork_right_rounded : Icons.fork_left_rounded;
  }
  if (t.startsWith('merge')) return Icons.merge_rounded;
  if (t == 'right') return Icons.turn_right_rounded;
  if (t == 'left') return Icons.turn_left_rounded;
  return Icons.straight_rounded;
}
