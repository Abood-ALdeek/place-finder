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
    final found = await service.searchCategory(categoryById(catId)!,
        lat: 32.0728, lng: 36.0880, radiusMeters: 3000, arabic: true);
    final places = await service.withRoadTimes(found, lat: 32.0728, lng: 36.0880);
    // ignore: avoid_print
    print('${places.length} results (sorted by road time)');
    for (final p in places.take(15)) {
      final road = p.roadSeconds == null ? '' : ' | road ${p.roadMeters} m, ${(p.roadSeconds! / 60).toStringAsFixed(1)} min';
      // ignore: avoid_print
      print('  ${p.id.substring(0, p.id.length.clamp(0, 14))} | ${p.title(true)} | straight ${p.distance.round()} m$road');
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
}
