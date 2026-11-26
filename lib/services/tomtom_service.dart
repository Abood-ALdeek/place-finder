import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/categories.dart';
import '../models/place.dart';
import 'places_service.dart' show PlacesApiException;

/// Second source of places: the TomTom Search API (free plan, no card).
/// Its business listings fill many gaps in OpenStreetMap and usually include
/// phone numbers and websites.
class TomTomService {
  TomTomService(this.apiKey, {http.Client? client}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  bool get enabled => apiKey.trim().isNotEmpty;

  static const _cacheFor = Duration(minutes: 15);
  final _cache = <String, (DateTime, Map<String, dynamic>)>{};

  /// Places of [category] around a point, using TomTom's category names.
  Future<List<Place>> searchCategory(
    Category category, {
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
    String? query,
  }) async {
    final q = query ?? category.tomtomQuery;
    if (!enabled || q.isEmpty) return const [];
    final json = await _get(
      uri('categorySearch', q, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic, limit: 100),
    );
    return parse(
      json,
      category: category,
      fromLat: lat,
      fromLng: lng,
    ).where((p) => p.distance <= radiusMeters * 1.1).toList();
  }

  /// Places whose name or type matches [query]; with [nearbyOnly] false the
  /// whole region is searched (nearest first).
  Future<List<Place>> searchText(
    String query, {
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
    bool nearbyOnly = true,
    Category? category,
    String? country,
  }) async {
    if (!enabled) return const [];
    final json = await _get(
      uri(
        'poiSearch',
        query,
        lat: lat,
        lng: lng,
        radiusMeters: nearbyOnly ? radiusMeters : null,
        arabic: arabic,
        limit: 100,
        country: nearbyOnly ? null : country,
      ),
    );
    return parse(json, category: category, fromLat: lat, fromLng: lng);
  }

  Uri uri(
    String endpoint,
    String query, {
    required double lat,
    required double lng,
    required int? radiusMeters,
    required bool arabic,
    required int limit,
    String? country,
  }) =>
      // Uri.https encodes the path itself; encoding the query here too sent
      // "shopping%20center" literally and TomTom answered with any shop.
      // A "/" would split the path, so it becomes a space.
      Uri.https('api.tomtom.com', '/search/2/$endpoint/${query.replaceAll('/', ' ').trim()}.json', {
        'key': apiKey,
        'lat': '$lat',
        'lon': '$lng',
        if (radiusMeters != null) 'radius': '$radiusMeters',
        if (country != null) 'countrySet': country.toUpperCase(),
        'limit': '$limit',
        'language': arabic ? 'ar' : 'en-US',
      });

  static List<Place> parse(
    Map<String, dynamic> json, {
    Category? category,
    required double fromLat,
    required double fromLng,
  }) {
    final places = <Place>[];
    for (final r in (json['results'] as List? ?? const [])) {
      final m = r as Map<String, dynamic>;
      final poi = m['poi'] as Map<String, dynamic>?;
      final pos = m['position'] as Map<String, dynamic>?;
      final name = (poi?['name'] as String?)?.trim();
      if (poi == null || pos == null || name == null || name.isEmpty) continue;
      final lat = (pos['lat'] as num).toDouble();
      final lng = (pos['lon'] as num).toDouble();
      final ttCats = [
        for (final c in (poi['classifications'] as List? ?? const []))
          ((c as Map<String, dynamic>)['code'] as String? ?? '').toLowerCase(),
      ];
      places.add(
        Place(
          id: 'tt:${m['id']}',
          lat: lat,
          lng: lng,
          distance: distanceMeters(fromLat, fromLng, lat, lng),
          nameAr: name,
          nameEn: name,
          category: category ?? categoryForTomTom(ttCats),
          address: (m['address'] as Map<String, dynamic>?)?['freeformAddress'] as String?,
          phone: (poi['phone'] as String?)?.trim(),
          website: (poi['url'] as String?)?.trim(),
        ),
      );
    }
    return places;
  }

  Future<Map<String, dynamic>> _get(Uri uri) async {
    final key = uri.toString();
    final hit = _cache[key];
    if (hit != null && DateTime.now().difference(hit.$1) < _cacheFor) return hit.$2;
    final http.Response res;
    try {
      res = await _client.get(uri).timeout(const Duration(seconds: 20));
    } catch (e) {
      throw PlacesApiException('network: $e');
    }
    final json = res.bodyBytes.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    if (res.statusCode != 200) {
      final detail =
          (json['detailedError'] as Map<String, dynamic>?)?['message'] ??
          (json['errorText'] as String?) ??
          'HTTP ${res.statusCode}';
      throw PlacesApiException('TomTom: $detail', statusCode: res.statusCode);
    }
    _cache[key] = (DateTime.now(), json);
    return json;
  }
}
