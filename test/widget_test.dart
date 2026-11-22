import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:latlong2/latlong.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/models/place.dart';
import 'package:place_finder/services/places_service.dart';
import 'package:place_finder/services/routes_service.dart';
import 'package:place_finder/services/tomtom_service.dart';

http.Response jsonResponse(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status, headers: {'content-type': 'application/json'});

void main() {
  test('category ids are unique and popular ids exist', () {
    final ids = categories.map((c) => c.id).toList();
    expect(ids.toSet().length, ids.length);
    for (final id in popularCategoryIds) {
      expect(categoryById(id), isNotNull, reason: id);
    }
    for (final s in Section.values) {
      expect(categoriesIn(s), isNotEmpty, reason: s.name);
    }
  });

  test('category search works in Arabic and English, ignoring letter variants', () {
    expect(searchCategories('pharm').map((c) => c.id), contains('pharmacy'));
    expect(searchCategories('صيدلية').map((c) => c.id), contains('pharmacy'));
    expect(searchCategories('مستشفي').map((c) => c.id), contains('hospital'));
    expect(searchCategories('عرس').map((c) => c.id), contains('banquet'));
    expect(exactCategory('banks')?.id, 'bank');
    expect(exactCategory('بنوك')?.id, 'bank');
  });

  test('Geoapify categories map back to an app category', () {
    expect(categoryForGeo(['healthcare', 'healthcare.pharmacy'])?.id, 'pharmacy');
    expect(categoryForGeo(['religion.place_of_worship.islam'])?.id, 'mosque');
    expect(categoryForGeo(['something.else']), isNull);
  });

  test('distance is roughly right', () {
    expect(distanceMeters(30, 31, 30.01, 31), closeTo(1112, 5));
  });

  test('place parses Geoapify properties with Arabic and English names', () {
    final p = Place.fromGeoapify({
      'place_id': 'abc',
      'name': 'Al Azaby',
      'name_international': {'ar': 'العزبي', 'en': 'Al Azaby'},
      'lat': 30.01,
      'lon': 31.0,
      'categories': ['healthcare', 'healthcare.pharmacy'],
      'address_line2': 'شارع طلعت حرب, القاهرة',
      'datasource': {
        'raw': {'phone': '+20 2 1234;+20 2 5678', 'opening_hours': '24/7'},
      },
    }, fromLat: 30, fromLng: 31);
    expect(p.title(true), 'العزبي');
    expect(p.title(false), 'Al Azaby');
    expect(p.category?.id, 'pharmacy');
    expect(p.phone, '+20 2 1234');
    expect(p.openingHours, '24/7');
    expect(p.distance, closeTo(1112, 5));
  });

  test('unnamed places show the category name', () {
    final p = Place.fromGeoapify({'lat': 30.0, 'lon': 31.0}, category: categoryById('atm'), fromLat: 30, fromLng: 31);
    expect(p.hasName, isFalse);
    expect(p.title(true), 'صرافات آلية');
  });

  Map<String, dynamic> feature(String id, String name, double lat, [List<String> cats = const []]) => {
        'properties': {'place_id': id, 'name': name, 'lat': lat, 'lon': 31.0, 'categories': cats},
      };

  test('category search combines the category, words in both languages, nearest first', () async {
    final asked = <Uri>[];
    final client = MockClient((req) async {
      asked.add(req.url);
      if (req.url.path == '/v2/places') {
        final cats = req.url.queryParameters['categories']!;
        if (cats.startsWith('healthcare.pharmacy')) {
          return jsonResponse({'features': [feature('far', 'Far', 30.02), feature('near', 'Near', 30.001)]});
        }
        return jsonResponse({'features': []});
      }
      // Word search finds a pharmacy that has no pharmacy tag.
      return jsonResponse({
        'results': [
          {'place_id': 'w', 'name': 'صيدلية النور', 'lat': 30.005, 'lon': 31.0},
        ],
      });
    });
    final places = await PlacesService('k', client: client)
        .searchCategory(categoryById('pharmacy')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    final main = asked.firstWhere((u) => u.path == '/v2/places');
    expect(main.queryParameters['categories'], 'healthcare.pharmacy,commercial.health_and_beauty.pharmacy');
    expect(main.queryParameters['filter'], 'circle:31.0,30.0,3000');
    expect(main.queryParameters['limit'], '200');
    expect(asked.where((u) => u.path == '/v1/geocode/search').map((u) => u.queryParameters['text']),
        containsAll(['صيدلية', 'pharmacy']));
    expect(places.map((p) => p.id), ['near', 'w', 'far']);
  });

  test('malls include supermarkets that are called "مول" (common in Jordan)', () async {
    final client = MockClient((req) async {
      if (req.url.path == '/v2/places' && req.url.queryParameters['categories']!.contains('commercial.supermarket')) {
        return jsonResponse({
          'features': [
            feature('sameh', 'سامح مول', 30.002, ['commercial.supermarket']),
            feature('shop', 'سوبر ماركت العز', 30.001, ['commercial.supermarket']),
          ],
        });
      }
      return jsonResponse({'features': [], 'results': []});
    });
    final places = await PlacesService('k', client: client)
        .searchCategory(categoryById('mall')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(places.map((p) => p.id), ['sameh']);
    expect(places.single.category?.id, 'mall');
  });

  test('word searches never put unrelated shops in a category', () async {
    final client = MockClient((req) async {
      if (req.url.path == '/v1/geocode/search') {
        // A loose search for "مول" also returns a fish shop and a salon.
        return jsonResponse({
          'results': [
            {'place_id': 'fish', 'name': 'مسمكة صلاح الدين', 'lat': 30.001, 'lon': 31.0},
            {'place_id': 'salon', 'name': 'صالون وردة البنفسج', 'lat': 30.001, 'lon': 31.0},
            {'place_id': 'mall', 'name': 'حجازي مول', 'lat': 30.002, 'lon': 31.0},
          ],
        });
      }
      return jsonResponse({'features': []});
    });
    final places = await PlacesService('k', client: client)
        .searchCategory(categoryById('mall')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(places.map((p) => p.id), ['mall']);
  });

  test('the same place found twice is shown once', () {
    final a = Place.fromGeoapify({'place_id': '1', 'name': 'العقرباوي مول', 'lat': 30.0, 'lon': 31.0},
        fromLat: 30, fromLng: 31);
    final b = Place.fromGeoapify({'place_id': '2', 'name': 'العقرباوي مول', 'lat': 30.0002, 'lon': 31.0},
        fromLat: 30, fromLng: 31);
    final elsewhere = Place.fromGeoapify({'place_id': '3', 'name': 'العقرباوي مول', 'lat': 30.02, 'lon': 31.0},
        fromLat: 30, fromLng: 31);
    expect(PlacesService.merge([[a], [b, a], [elsewhere]]).map((p) => p.id), ['1', '3']);
  });

  test('categories without Geoapify names search by words in both languages', () async {
    final texts = <String>[];
    final client = MockClient((req) async {
      texts.add(req.url.queryParameters['text']!);
      return jsonResponse({
        'results': [
          {'place_id': 'h', 'name': 'قاعة ليلتي', 'lat': 30.001, 'lon': 31.0},
          {'place_id': 'x', 'name': 'Too far', 'lat': 31.0, 'lon': 31.0},
        ],
      });
    });
    final places = await PlacesService('k', client: client)
        .searchCategory(categoryById('banquet')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(texts, containsAll(['قاعة أفراح', 'wedding hall']));
    expect(places.map((p) => p.id), ['h']);
    expect(places.single.category?.id, 'banquet');
  });

  test('a search by name also finds places further away, inside the country', () async {
    final asked = <Uri>[];
    final client = MockClient((req) async {
      asked.add(req.url);
      if (req.url.path == '/v1/geocode/reverse') {
        return jsonResponse({
          'results': [
            {'country_code': 'jo'},
          ],
        });
      }
      final wide = req.url.queryParameters['filter'] == 'countrycode:jo';
      return jsonResponse({
        'results': [
          if (wide) {'place_id': 'far', 'name': 'مستشفى الأمير فيصل', 'lat': 30.3, 'lon': 31.0},
        ],
      });
    });
    final r = await PlacesService('k', client: client)
        .searchText('مستشفى الأمير فيصل', lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(r.places.map((p) => p.id), ['far']);
    expect(r.exact, isTrue);
    // The wide search never runs without a country limit.
    final searches = asked.where((u) => u.path == '/v1/geocode/search');
    expect(searches.every((u) => u.queryParameters.containsKey('filter')), isTrue);
  });

  test('a search by name shows only places with that name', () async {
    final client = MockClient((req) async => jsonResponse({
          'results': [
            {'place_id': 'a', 'name': 'صيدلية الأزهار', 'lat': 30.001, 'lon': 31.0},
            {'place_id': 'b', 'name': 'صيدلية النور', 'lat': 30.002, 'lon': 31.0},
            {'place_id': 'c', 'name': 'مخبز الأزهار', 'lat': 30.003, 'lon': 31.0},
            {'place_id': 'd', 'name': 'صَيْدَلِيَّة ازهار الشفاء', 'lat': 30.004, 'lon': 31.0},
          ],
        }));
    final r = await PlacesService('k', client: client)
        .searchText('صيدلية الازهار', lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(r.exact, isTrue);
    expect(r.places.map((p) => p.id), ['a', 'd']);
  });

  test('when nothing matches the name, similar places come back marked as not exact', () async {
    final client = MockClient((req) async => jsonResponse({
          'results': [
            {'place_id': 'b', 'name': 'صيدلية النور', 'lat': 30.002, 'lon': 31.0},
          ],
        }));
    final r = await PlacesService('k', client: client)
        .searchText('معاذ مول', lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(r.exact, isFalse);
    expect(r.places.map((p) => p.id), ['b']);
  });

  test('places in other countries far away are never shown', () async {
    final client = MockClient((req) async => jsonResponse({
          'results': [
            {'place_id': 'cairo', 'name': 'Sameh Mall', 'lat': 30.04, 'lon': 31.23},
          ],
        }));
    final r = await PlacesService('k', client: client)
        .searchText('Sameh Mall', lat: 32.07, lng: 36.09, radiusMeters: 3000, arabic: false);
    expect(r.places, isEmpty);
  });

  test('TomTom results are merged in and fill in missing phone numbers', () async {
    final osm = MockClient((req) async {
      if (req.url.path == '/v2/places' && req.url.queryParameters['categories']!.startsWith('healthcare.pharmacy')) {
        return jsonResponse({'features': [feature('osm1', 'صيدلية النور', 30.001)]});
      }
      return jsonResponse({'features': [], 'results': []});
    });
    final tt = MockClient((req) async {
      expect(req.url.host, 'api.tomtom.com');
      return jsonResponse({
        'results': [
          {
            'id': 'a',
            'poi': {'name': 'صيدلية النور', 'phone': '+962 5 111 2222', 'classifications': [{'code': 'PHARMACY'}]},
            'position': {'lat': 30.0011, 'lon': 31.0},
            'address': {'freeformAddress': 'الزرقاء'},
          },
          {
            'id': 'b',
            'poi': {'name': 'صيدلية الشفاء', 'phone': '+962 5 333 4444'},
            'position': {'lat': 30.004, 'lon': 31.0},
          },
        ],
      });
    });
    final service = PlacesService('k', client: osm, tomtom: TomTomService('t', client: tt));
    final places =
        await service.searchCategory(categoryById('pharmacy')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(places.map((p) => p.title(true)), ['صيدلية النور', 'صيدلية الشفاء']);
    expect(places.first.phone, '+962 5 111 2222'); // OSM record, phone from TomTom
  });

  test('TomTom receives the search words exactly once encoded', () {
    final uri = TomTomService('t').uri('categorySearch', 'shopping center',
        lat: 32, lng: 36, radiusMeters: 3000, arabic: true, limit: 100);
    expect(uri.path, '/search/2/categorySearch/shopping%20center.json');
    final ar = TomTomService('t').uri('poiSearch', 'سامح مول',
        lat: 32, lng: 36, radiusMeters: 3000, arabic: true, limit: 50);
    expect(Uri.decodeComponent(ar.path), '/search/2/poiSearch/سامح مول.json');
    expect(ar.toString(), isNot(contains('%25')));
  });

  test('without a TomTom key only Geoapify is asked', () async {
    final hosts = <String>{};
    final client = MockClient((req) async {
      hosts.add(req.url.host);
      return jsonResponse({'features': [], 'results': []});
    });
    await PlacesService('k', client: client, tomtom: TomTomService('', client: client))
        .searchCategory(categoryById('cafe')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: true);
    expect(hosts, {'api.geoapify.com'});
  });

  test('repeated searches come from the cache', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return jsonResponse({'features': [], 'results': []});
    });
    final service = PlacesService('k', client: client);
    for (var i = 0; i < 3; i++) {
      await service.searchCategory(categoryById('pharmacy')!, lat: 30, lng: 31, radiusMeters: 3000, arabic: false);
    }
    // First search: category + Arabic words + English words + related categories.
    expect(calls, 4);
  });

  test('API error messages reach the user', () async {
    final client = MockClient((_) async => jsonResponse({'message': 'Invalid apiKey'}, 401));
    expect(
      () => PlacesService('k', client: client).searchText('x', lat: 0, lng: 0, radiusMeters: 1000, arabic: false),
      throwsA(isA<PlacesApiException>().having((e) => e.message, 'message', 'Invalid apiKey')),
    );
  });

  test('route parsing reads points, steps, distance and time', () {
    final r = RoutesService.parseRoute({
      'geometry': {
        'type': 'MultiLineString',
        'coordinates': [
          [
            [31.0, 30.0],
            [31.001, 30.0],
            [31.001, 30.001],
          ],
        ],
      },
      'properties': {
        'distance': 1500,
        'time': 420.4,
        'legs': [
          {
            'steps': [
              {
                'from_index': 0,
                'to_index': 1,
                'distance': 100,
                'instruction': {'text': 'Turn left onto Main St.', 'type': 'Left', 'streets': ['شارع رمسيس']},
              },
              {
                'from_index': 1,
                'to_index': 2,
                'distance': 110,
                'instruction': {'text': 'Exit the roundabout.', 'type': 'Roundabout', 'roundabout_exit': 2},
              },
            ],
          },
        ],
      },
    });
    expect(r.points.length, 3);
    expect(r.distanceMeters, 1500);
    expect(r.duration, const Duration(seconds: 420));
    expect(r.steps.first.end.longitude, closeTo(31.001, 1e-9));
    expect(r.steps.first.instruction(false), 'Turn left onto Main St.');
    expect(r.steps.first.instruction(true), 'انعطف إلى اليسار إلى شارع رمسيس');
    expect(r.steps[1].instruction(true), 'عند الدوار اسلك المخرج الثاني');
  });

  test('Arabic instructions cover the common turns', () {
    RouteStep step(String type) => RouteStep(text: '', type: type, streets: const [], distanceMeters: 0, end: LatLng(0, 0));
    expect(arabicInstruction(step('SlightRight')), 'انعطف قليلاً إلى اليمين');
    expect(arabicInstruction(step('SharpLeft')), 'انعطف بحدة إلى اليسار');
    expect(arabicInstruction(step('StayRight')), 'ابقَ على اليمين');
    expect(arabicInstruction(step('DestinationReached')), 'وصلت إلى وجهتك');
    expect(arabicInstruction(step('Continue')), 'تابع للأمام');
  });
}
