// Runs the app's real search against the live services and prints what each
// part returns. Not part of the normal test suite (needs internet + keys):
//   flutter test tool/live_search_test.dart --dart-define=CAT=mall
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/services/places_service.dart';
import 'package:place_finder/services/tomtom_service.dart';

void main() {
  test('live category search', () async {
    final keys = jsonDecode(File('keys.json').readAsStringSync()) as Map<String, dynamic>;
    const catId = String.fromEnvironment('CAT', defaultValue: 'mall');
    final service = PlacesService(
      keys['GEOAPIFY_API_KEY'] as String,
      tomtom: TomTomService(keys['TOMTOM_API_KEY'] as String),
    );
    final places = await service.searchCategory(categoryById(catId)!,
        lat: 32.0728, lng: 36.0880, radiusMeters: 3000, arabic: true);
    // ignore: avoid_print
    print('${places.length} results');
    for (final p in places.take(15)) {
      // ignore: avoid_print
      print('  ${p.id.substring(0, p.id.length.clamp(0, 14))} | ${p.title(true)} | ${p.distance.round()} m');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
