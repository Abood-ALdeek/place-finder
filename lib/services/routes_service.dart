import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';

import 'places_service.dart' show PlacesApiException;

enum TravelMode { drive, walk }

class RouteStep {
  const RouteStep({
    required this.text,
    required this.type,
    required this.streets,
    required this.distanceMeters,
    required this.end,
    this.roundaboutExit,
  });

  /// English instruction from Geoapify.
  final String text;

  /// Maneuver type, e.g. Right, SlightLeft, Roundabout, DestinationReached.
  final String type;
  final List<String> streets;
  final int distanceMeters;
  final LatLng end;
  final int? roundaboutExit;

  /// Instruction in the app language. Geoapify has no Arabic text, so the
  /// Arabic one is built from the maneuver type and street name.
  String instruction(bool arabic) => arabic ? arabicInstruction(this) : text;
}

class RouteInfo {
  const RouteInfo({
    required this.points,
    required this.distanceMeters,
    required this.duration,
    required this.steps,
  });

  final List<LatLng> points;
  final int distanceMeters;
  final Duration duration;
  final List<RouteStep> steps;
}

/// Turn-by-turn routes from the Geoapify Routing API.
class RoutesService {
  RoutesService(this.apiKey, {http.Client? client}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  Future<RouteInfo> route({required LatLng from, required LatLng to, required TravelMode mode}) async {
    final uri = Uri.https('api.geoapify.com', '/v1/routing', {
      'waypoints': '${from.latitude},${from.longitude}|${to.latitude},${to.longitude}',
      'mode': mode == TravelMode.drive ? 'drive' : 'walk',
      'details': 'instruction_details',
      'lang': 'en',
      'apiKey': apiKey,
    });
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 20));
    } catch (e) {
      throw PlacesApiException('network: $e');
    }
    final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      throw PlacesApiException(json['message'] as String? ?? 'HTTP ${res.statusCode}',
          statusCode: res.statusCode);
    }
    final features = json['features'] as List? ?? const [];
    if (features.isEmpty) throw PlacesApiException('no route');
    return parseRoute(features.first as Map<String, dynamic>);
  }

  static RouteInfo parseRoute(Map<String, dynamic> feature) {
    final props = feature['properties'] as Map<String, dynamic>? ?? const {};
    final geometry = feature['geometry'] as Map<String, dynamic>? ?? const {};
    // MultiLineString: one line per leg; step indexes point into its leg's line.
    final lines = <List<LatLng>>[
      for (final line in (geometry['coordinates'] as List? ?? const []))
        [
          for (final c in line as List)
            LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble()),
        ],
    ];
    final steps = <RouteStep>[];
    final legs = props['legs'] as List? ?? const [];
    for (var l = 0; l < legs.length && l < lines.length; l++) {
      for (final s in ((legs[l] as Map<String, dynamic>)['steps'] as List? ?? const [])) {
        final step = s as Map<String, dynamic>;
        final ins = step['instruction'] as Map<String, dynamic>? ?? const {};
        final to = ((step['to_index'] as num?)?.toInt() ?? 0).clamp(0, lines[l].length - 1);
        steps.add(RouteStep(
          text: ins['text'] as String? ?? '',
          type: ins['type'] as String? ?? '',
          streets: (ins['streets'] as List?)?.cast<String>() ?? const [],
          roundaboutExit: (ins['roundabout_exit'] as num?)?.toInt(),
          distanceMeters: (step['distance'] as num?)?.round() ?? 0,
          end: lines[l][to],
        ));
      }
    }
    return RouteInfo(
      points: [for (final line in lines) ...line],
      distanceMeters: (props['distance'] as num?)?.round() ?? 0,
      duration: Duration(seconds: (props['time'] as num?)?.round() ?? 0),
      steps: steps,
    );
  }
}

const _ordinalsAr = ['الأول', 'الثاني', 'الثالث', 'الرابع', 'الخامس', 'السادس', 'السابع', 'الثامن'];

String arabicInstruction(RouteStep s) {
  final t = s.type.toLowerCase();
  final street = s.streets.isEmpty ? null : s.streets.first;
  String onto(String verb) => street == null ? verb : '$verb إلى $street';

  if (t.startsWith('destination')) return 'وصلت إلى وجهتك';
  if (t.startsWith('start')) return street == null ? 'ابدأ السير' : 'ابدأ على $street';
  if (t.contains('roundabout')) {
    final n = s.roundaboutExit;
    final exit = n != null && n >= 1 && n <= _ordinalsAr.length ? 'المخرج ${_ordinalsAr[n - 1]}' : 'المخرج';
    return onto('عند الدوار اسلك $exit');
  }
  if (t.contains('uturn')) return 'استدر للخلف';
  final right = t.contains('right');
  final side = right ? 'اليمين' : 'اليسار';
  if (t.startsWith('sharp')) return onto('انعطف بحدة إلى $side');
  if (t.startsWith('slight')) return onto('انعطف قليلاً إلى $side');
  if (t.startsWith('stay') || t.startsWith('keep')) {
    if (t.contains('straight')) return onto('تابع للأمام');
    return onto('ابقَ على $side');
  }
  if (t.startsWith('ramp') || t.startsWith('exit')) return onto('اسلك المخرج على $side');
  if (t.startsWith('merge')) return onto('اندمج في الطريق');
  if (t == 'right' || t == 'left') return onto('انعطف إلى $side');
  if (t.contains('ferry')) return 'اركب العبّارة';
  return street == null ? 'تابع للأمام' : 'تابع على $street';
}
