import 'dart:convert';

import 'package:http/http.dart' as http;

import '../data/categories.dart';
import '../models/place.dart';
import 'tomtom_service.dart';

/// Result of a search by name.
class TextSearchResult {
  const TextSearchResult(this.places, {required this.exact});

  final List<Place> places;

  /// False when nothing matched the name exactly and [places] are only
  /// similar names.
  final bool exact;
}

class PlacesApiException implements Exception {
  PlacesApiException(this.message, {this.statusCode});
  final String message;
  final int? statusCode;

  /// No answer at all (offline, timeout), as opposed to an error reply.
  bool get isNetwork => statusCode == null && message.startsWith('network');
  bool get isKeyProblem => statusCode == 401 || statusCode == 403;
  bool get isRateLimited => statusCode == 429;

  @override
  String toString() => message;
}

/// Finds places with the Geoapify Places and Geocoding APIs.
///
/// OpenStreetMap data is uneven: many places are tagged with the wrong
/// category, or only carry the word in their name. So every category search
/// runs several queries at once and merges them:
///   1. the category itself (up to [categoryLimit] places),
///   2. a search by words, in Arabic and in English,
///   3. related categories filtered by name ([Category.extraGeo]).
class PlacesService {
  PlacesService(this.apiKey, {http.Client? client, this.tomtom}) : _client = client ?? http.Client();

  final String apiKey;
  final http.Client _client;

  /// Optional second source (only used when a TomTom key is set).
  final TomTomService? tomtom;
  bool get _useTomTom => tomtom?.enabled ?? false;

  static const categoryLimit = 200;
  static const _cacheFor = Duration(minutes: 15);
  final _cache = <String, (DateTime, Map<String, dynamic>)>{};

  /// Map tiles. TomTom's map (own data, Arabic street names) when its key is
  /// set: Geoapify's OpenStreetMap copy draws parts of Zarqa as water at
  /// street zoom. Otherwise Geoapify; `{r}` becomes `@2x` on sharp screens.
  String get tileUrl => _useTomTom
      ? 'https://api.tomtom.com/map/1/tile/basic/main/{z}/{x}/{y}.png?tileSize=512&key=${tomtom!.apiKey}'
      : 'https://maps.geoapify.com/v1/tile/osm-bright/{z}/{x}/{y}{r}.png?apiKey=$apiKey';

  /// Credit line shown on the map for [tileUrl].
  String get tileCredit => _useTomTom ? '© TomTom' : 'Powered by Geoapify · © OpenMapTiles © OpenStreetMap';

  /// TomTom tiles are fetched at 512 px, which already looks sharp.
  bool get tilesAreLarge => _useTomTom;

  /// Nearby places in [category], nearest first.
  Future<List<Place>> searchCategory(
    Category category, {
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
  }) async {
    Future<List<Place>> byCategories(List<String> cats, {int limit = categoryLimit}) async {
      final json = await _get(
        categoryUri(
          categories: cats,
          lat: lat,
          lng: lng,
          radiusMeters: radiusMeters,
          arabic: arabic,
          key: apiKey,
          limit: limit,
        ),
      );
      return [
        for (final f in (json['features'] as List? ?? const []))
          Place.fromGeoapify(
            ((f as Map<String, dynamic>)['properties'] as Map<String, dynamic>?) ?? const {},
            category: category,
            fromLat: lat,
            fromLng: lng,
          ),
      ];
    }

    // Word searches are loose (a search for "مول" also returns a fish shop
    // nearby). A result counts only when its name contains the word, or the
    // source itself says it is this kind of place.
    bool belongs(Place p, String word) => nameHasAnyKeyWord(p, word) || (p.category?.id == category.id);

    Future<List<Place>> byWords(String q) =>
        _geocode(q, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic, nearbyOnly: true).then(
          (places) => [
            for (final p in places)
              if (belongs(p, q)) p.withCategory(category),
          ],
        );

    final searches = <Future<List<Place>>>[
      if (category.geo.isNotEmpty)
        byCategories(category.geo).then(
          (places) =>
              // Building outlines (e.g. industrial) are mostly unnamed noise.
              category.geo.any((g) => g.startsWith('building.')) ? places.where((p) => p.hasName).toList() : places,
        ),
      byWords(category.queryAr),
      byWords(category.queryEn),
      for (final w in category.extraWords) byWords(w),
      if (category.extraGeo.isNotEmpty)
        byCategories(category.extraGeo).then((places) => places.where((p) => _nameMatches(p, category)).toList()),
      if (_useTomTom) ...[
        if (category.tomtomQuery.isNotEmpty)
          tomtom!.searchCategory(category, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic),
        for (final q in category.tomtomExtra)
          tomtom!
              .searchCategory(category, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic, query: q)
              .then((places) => places.where((p) => _nameMatches(p, category)).toList()),
        for (final w in category.extraWords)
          tomtom!
              .searchText(w, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic)
              .then(
                (places) => [
                  for (final p in places)
                    if (belongs(p, w)) p.withCategory(category),
                ],
              ),
        tomtom!
            .searchText(category.queryAr, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic)
            .then(
              (places) => [
                for (final p in places)
                  if (belongs(p, category.queryAr)) p.withCategory(category),
              ],
            ),
      ],
    ];
    final merged = _merge(await _settle(searches));
    if (category.excludeWords.isEmpty) return merged;
    // e.g. drop "عيادة …" from hospitals and "مستشفى …" from clinics.
    return merged.where((p) => !_nameHasAnyOf(p, category.excludeWords)).toList();
  }

  /// True when the name holds one of [phrases]; a phrase of several words
  /// matches when every word appears ("مجمع طبي" matches "مجمع الهلال الطبي").
  static bool _nameHasAnyOf(Place p, List<String> phrases) =>
      phrases.any((phrase) => nameHasAllWords(p, queryWords(phrase)));

  /// Search for a specific place or anything by words ("معاذ مول",
  /// "مستشفى الأمير فيصل", "كنافة"). Looks nearby first, then further away
  /// but only inside the user's own country and at most [maxWideMeters].
  ///
  /// Only places whose name contains every word of the query are returned.
  /// If none match exactly, the closest similar names are returned with
  /// [TextSearchResult.exact] false so the screen can say so.
  Future<TextSearchResult> searchText(
    String query, {
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
  }) async {
    final country = await countryCode(lat, lng);
    final results = await _settle([
      _geocode(query, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic, nearbyOnly: true),
      _geocode(
        query,
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
        arabic: arabic,
        nearbyOnly: false,
        country: country,
      ),
      if (_useTomTom) ...[
        tomtom!.searchText(query, lat: lat, lng: lng, radiusMeters: radiusMeters, arabic: arabic),
        tomtom!.searchText(
          query,
          lat: lat,
          lng: lng,
          radiusMeters: radiusMeters,
          arabic: arabic,
          nearbyOnly: false,
          country: country,
        ),
      ],
    ]);
    final all = _merge(results).where((p) => p.distance <= maxWideMeters).toList();
    final words = queryWords(query);
    final exact = all.where((p) => nameHasAllWords(p, words)).toList();
    if (exact.isNotEmpty || all.isEmpty) return TextSearchResult(exact, exact: true);
    return TextSearchResult(all.take(20).toList(), exact: false);
  }

  /// Name searches never reach further than this (and stay in the country).
  static const maxWideMeters = 200000;

  /// Words that must appear in a place's name: Arabic letters folded, "ال"
  /// dropped so "مستشفى الزرقاء" matches "مستشفى زرقاء", one-letter bits ignored.
  static List<String> queryWords(String text) => [
    for (final w in normalizeText(text).split(RegExp(r'[\s\-_.,،/()]+')))
      if (_stripAl(w).length >= 2) _stripAl(w),
  ];

  static String _stripAl(String w) => w.startsWith('ال') && w.length > 3 ? w.substring(2) : w;

  /// Words too general to identify a kind of place on their own.
  static const _genericWords = {
    'محل',
    'مكتب',
    'مركز',
    'مؤسسه',
    'شركه',
    'shop',
    'store',
    'office',
    'center',
    'centre',
    'and',
    'سيارات',
    'سياره',
    'محطه',
    'car',
    'cars',
    'vehicle',
    'station',
  };

  /// For category word searches: the name holds at least one specific word
  /// of [query] ("قاعة ليلتي" belongs to "قاعة أفراح"; "محل الأمل" does not
  /// belong to "محل دخان").
  static bool nameHasAnyKeyWord(Place p, String query) {
    final words = queryWords(query).where((w) => !_genericWords.contains(w)).toList();
    if (words.isEmpty) return false;
    return words.any((w) => nameHasAllWords(p, [w]));
  }

  static bool nameHasAllWords(Place p, List<String> words) {
    if (words.isEmpty) return true;
    final name = [p.nameAr, p.nameEn].whereType<String>().map(normalizeText).join(' ');
    final compact = name.replaceAll(' ', '');
    return words.every((w) => name.contains(w) || compact.contains(w));
  }

  static const roadLimit = 40;
  final _roadCache = <String, (int, int)>{};

  /// Adds real driving distance and time (Geoapify Route Matrix) to the
  /// [roadLimit] places nearest in a straight line, and returns the list
  /// sorted by who is reached first. If the service fails, the places come
  /// back unchanged.
  Future<List<Place>> withRoadTimes(
    List<Place> places, {
    required double lat,
    required double lng,
    int limit = roadLimit,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    if (places.isEmpty) return places;
    final byStraight = [...places]..sort((a, b) => a.distance.compareTo(b.distance));
    final targets = byStraight.take(limit).toList();
    String key(Place p) => '${lat.toStringAsFixed(4)},${lng.toStringAsFixed(4)}>${p.id}';
    final missing = targets.where((p) => !_roadCache.containsKey(key(p))).toList();

    if (missing.isNotEmpty) {
      try {
        final res = await _client
            .post(
              Uri.https('api.geoapify.com', '/v1/routematrix', {'apiKey': apiKey}),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({
                'mode': 'drive',
                'sources': [
                  {
                    'location': [lng, lat],
                  },
                ],
                'targets': [
                  for (final p in missing)
                    {
                      'location': [p.lng, p.lat],
                    },
                ],
              }),
            )
            .timeout(timeout);
        if (res.statusCode == 200) {
          final json = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final row = ((json['sources_to_targets'] as List?)?.first as List?) ?? const [];
          for (final cell in row) {
            final c = cell as Map<String, dynamic>;
            final i = (c['target_index'] as num?)?.toInt();
            final m = (c['distance'] as num?)?.round();
            final s = (c['time'] as num?)?.round();
            if (i != null && m != null && s != null && i < missing.length) _roadCache[key(missing[i])] = (m, s);
          }
        }
      } catch (_) {
        // Keep straight-line distances.
      }
    }

    final out = [
      for (final p in places)
        if (_roadCache[key(p)] case (final m, final s)) p.withRoad(m, s) else p,
    ]..sort((a, b) => a.reachSeconds.compareTo(b.reachSeconds));
    return out;
  }

  /// Street address at a point ("شارع الملك عبدالله، الزرقاء"), for the
  /// emergency screen. Null when it cannot be found.
  Future<String?> addressAt(double lat, double lng, {required bool arabic}) async {
    try {
      final json = await _get(
        Uri.https('api.geoapify.com', '/v1/geocode/reverse', {
          'lat': '$lat',
          'lon': '$lng',
          'format': 'json',
          'lang': arabic ? 'ar' : 'en',
          'apiKey': apiKey,
        }),
      );
      final results = json['results'] as List? ?? const [];
      if (results.isEmpty) return null;
      final r = results.first as Map<String, dynamic>;
      return (r['formatted'] ?? r['address_line1']) as String?;
    } catch (_) {
      return null;
    }
  }

  final _cities = <String, String?>{};

  /// City and area at a point, e.g. "الزرقاء · حي رمزي".
  ///
  /// Uses the nearest mapped cities, towns and neighbourhoods around the
  /// exact point instead of administrative borders (which are often wrong
  /// near governorate edges and put Zarqa areas under Mafraq).
  Future<String?> cityAt(double lat, double lng, {required bool arabic}) async {
    final key = '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)},$arabic';
    if (_cities.containsKey(key)) return _cities[key];
    try {
      final json = await _get(
        Uri.https('api.geoapify.com', '/v2/places', {
          'categories': 'populated_place',
          'filter': 'circle:$lng,$lat,15000',
          'bias': 'proximity:$lng,$lat',
          'limit': '60',
          'lang': arabic ? 'ar' : 'en',
          'apiKey': apiKey,
        }),
      );
      final found = <PopulatedPlace>[
        for (final f in json['features'] as List? ?? const [])
          ?PopulatedPlace.fromFeature(f as Map<String, dynamic>, lat, lng),
      ];
      final text = placeLabel(found);
      if (text != null) return _cities[key] = text;
    } catch (_) {}
    // Fallback: the address lookup's own city field (never the governorate).
    try {
      final json = await _get(
        Uri.https('api.geoapify.com', '/v1/geocode/reverse', {
          'lat': '$lat',
          'lon': '$lng',
          'format': 'json',
          'lang': arabic ? 'ar' : 'en',
          'apiKey': apiKey,
        }),
      );
      final results = json['results'] as List? ?? const [];
      if (results.isEmpty) return null;
      final r = results.first as Map<String, dynamic>;
      return _cities[key] = (r['city'] ?? r['town'] ?? r['village'] ?? r['suburb']) as String?;
    } catch (_) {
      return null;
    }
  }

  final _countries = <String, String?>{};

  /// Two-letter country code at a point ("jo"), looked up once per area.
  Future<String?> countryCode(double lat, double lng) async {
    final key = '${lat.toStringAsFixed(1)},${lng.toStringAsFixed(1)}';
    if (_countries.containsKey(key)) return _countries[key];
    try {
      final json = await _get(
        Uri.https('api.geoapify.com', '/v1/geocode/reverse', {
          'lat': '$lat',
          'lon': '$lng',
          'format': 'json',
          'apiKey': apiKey,
        }),
      );
      final results = json['results'] as List? ?? const [];
      final code = results.isEmpty ? null : (results.first as Map<String, dynamic>)['country_code'] as String?;
      return _countries[key] = code?.toLowerCase();
    } catch (_) {
      return null; // the distance limit still applies
    }
  }

  Future<List<Place>> _geocode(
    String query, {
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
    required bool nearbyOnly,
    Category? category,
    String? country,
  }) async {
    final json = await _get(
      textUri(
        query: query,
        lat: lat,
        lng: lng,
        radiusMeters: radiusMeters,
        arabic: arabic,
        key: apiKey,
        nearbyOnly: nearbyOnly,
        country: country,
      ),
    );
    final places = [
      for (final r in (json['results'] as List? ?? const []))
        Place.fromGeoapify(r as Map<String, dynamic>, category: category, fromLat: lat, fromLng: lng),
    ];
    // Geocoding also returns streets and areas; keep real places.
    final points = places.where((p) => p.hasName).toList();
    return nearbyOnly ? points.where((p) => p.distance <= radiusMeters * 1.2).toList() : points;
  }

  static bool _nameMatches(Place p, Category c) {
    final names = [p.nameAr, p.nameEn].whereType<String>().map(normalizeText).join(' ');
    return c.nameWords.any((w) => names.contains(normalizeText(w)));
  }

  /// Waits for every search; one failing does not hide the others' results.
  static Future<List<List<Place>>> _settle(List<Future<List<Place>>> searches) async {
    Object? error;
    final results = await Future.wait(
      searches.map(
        (f) => f.catchError((Object e) {
          error ??= e;
          return <Place>[];
        }),
      ),
    );
    if (results.every((r) => r.isEmpty) && error != null) {
      throw error is PlacesApiException ? error! : PlacesApiException('$error');
    }
    return results;
  }

  /// Joins result lists, drops duplicates and sorts nearest first. Two
  /// records are the same place when they share an id, or sit within 80 m
  /// and one name contains the other (sources spell names a little
  /// differently). A duplicate's phone/website fill gaps in the kept record.
  static List<Place> merge(List<List<Place>> lists) => _merge(lists);

  static List<Place> _merge(List<List<Place>> lists) {
    final all = [for (final l in lists) ...l]..sort((a, b) => a.distance.compareTo(b.distance));
    final kept = <Place>[];
    final ids = <String>{};
    for (final p in all) {
      if (!ids.add(p.id)) continue;
      final i = p.hasName ? kept.indexWhere((k) => _samePlace(k, p)) : -1;
      if (i == -1) {
        kept.add(p);
      } else {
        kept[i] = kept[i].enrichedWith(p);
      }
    }
    return kept;
  }

  static bool _samePlace(Place a, Place b) {
    if (!a.hasName || distanceMeters(a.lat, a.lng, b.lat, b.lng) > 80) return false;
    String key(Place p, bool ar) => normalizeText(p.title(ar)).replaceAll(RegExp(r'[\s\-_.,،]'), '');
    for (final ar in [true, false]) {
      final x = key(a, ar), y = key(b, ar);
      if (x.length >= 3 && y.length >= 3 && (x.contains(y) || y.contains(x))) return true;
    }
    return false;
  }

  static Uri categoryUri({
    required List<String> categories,
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
    required String key,
    int limit = categoryLimit,
  }) => Uri.https('api.geoapify.com', '/v2/places', {
    'categories': categories.join(','),
    'filter': 'circle:$lng,$lat,$radiusMeters',
    'bias': 'proximity:$lng,$lat',
    'limit': '$limit',
    'lang': arabic ? 'ar' : 'en',
    'apiKey': key,
  });

  static Uri textUri({
    required String query,
    required double lat,
    required double lng,
    required int radiusMeters,
    required bool arabic,
    required String key,
    bool nearbyOnly = true,
    String? country,
  }) => Uri.https('api.geoapify.com', '/v1/geocode/search', {
    'text': query,
    if (nearbyOnly)
      'filter': 'circle:$lng,$lat,$radiusMeters'
    else if (country != null)
      'filter': 'countrycode:$country',
    'bias': 'proximity:$lng,$lat',
    'limit': '20',
    'lang': arabic ? 'ar' : 'en',
    'format': 'json',
    'apiKey': key,
  });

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
      throw PlacesApiException(json['message'] as String? ?? 'HTTP ${res.statusCode}', statusCode: res.statusCode);
    }
    _cache[key] = (DateTime.now(), json);
    return json;
  }
}

/// A city, town, village or neighbourhood near the user.
class PopulatedPlace {
  const PopulatedPlace(this.name, this.kind, this.km);

  final String name;

  /// "city", "town", "village", "suburb", "neighbourhood"…
  final String kind;
  final double km;

  static PopulatedPlace? fromFeature(Map<String, dynamic> f, double lat, double lng) {
    final p = f['properties'] as Map<String, dynamic>? ?? const {};
    final name = (p['name'] as String?)?.trim();
    final plat = (p['lat'] as num?)?.toDouble(), plng = (p['lon'] as num?)?.toDouble();
    if (name == null || name.isEmpty || plat == null || plng == null) return null;
    final kinds = [
      for (final c in (p['categories'] as List? ?? const []).cast<String>())
        if (c.startsWith('populated_place.')) c.substring(16),
    ];
    if (kinds.isEmpty) return null;
    return PopulatedPlace(name, kinds.last, distanceMeters(lat, lng, plat, plng) / 1000);
  }
}

/// "City · area" from the places around the user:
/// the nearest city within 10 km (else the nearest town / village within
/// 8 km), plus the nearest neighbourhood, town or village within 2 km.
String? placeLabel(List<PopulatedPlace> found) {
  PopulatedPlace? nearest(Set<String> kinds, double maxKm) {
    PopulatedPlace? best;
    for (final p in found) {
      if (kinds.contains(p.kind) && p.km <= maxKm && (best == null || p.km < best.km)) best = p;
    }
    return best;
  }

  final city = nearest({'city'}, 10) ?? nearest({'town'}, 8) ?? nearest({'village'}, 5);
  final area = nearest({'neighbourhood', 'suburb', 'quarter', 'town', 'village'}, 2);
  final parts = <String>[if (city != null) city.name, if (area != null && area.name != city?.name) area.name];
  return parts.isEmpty ? null : parts.join(' · ');
}
