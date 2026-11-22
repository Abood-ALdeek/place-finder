import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:place_finder/data/categories.dart';
import 'package:place_finder/models/place.dart';
import 'package:place_finder/screens/navigation_screen.dart' show distanceToRoute;
import 'package:place_finder/settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

Place pharmacy(String id) => Place(
      id: id,
      lat: 32.07,
      lng: 36.09,
      distance: 0,
      nameAr: 'صيدلية $id',
      category: categoryById('pharmacy'),
      phone: '+962 5 111',
      openingHours: '24/7',
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a place survives saving and loading, with a fresh distance', () {
    final saved = pharmacy('a').toJson();
    final back = Place.fromJson(saved, fromLat: 32.08, fromLng: 36.09);
    expect(back.title(true), 'صيدلية a');
    expect(back.category?.id, 'pharmacy');
    expect(back.phone, '+962 5 111');
    expect(back.openNow, isTrue);
    expect(back.distance, closeTo(1112, 5));
  });

  test('favorites are added, kept after restart and removed', () async {
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs, initialLanguage: 'ar');
    settings.toggleFavorite(pharmacy('a'));
    settings.toggleFavorite(pharmacy('b'));
    expect(settings.isFavorite('a'), isTrue);
    expect(settings.favorites().map((p) => p.id), ['b', 'a']); // newest first

    final reopened = AppSettings(prefs, initialLanguage: 'ar');
    expect(reopened.favorites().length, 2);
    reopened.toggleFavorite(pharmacy('a'));
    expect(reopened.isFavorite('a'), isFalse);
  });

  test('recent searches keep the newest 8 without duplicates', () async {
    final settings = AppSettings(await SharedPreferences.getInstance(), initialLanguage: 'ar');
    for (var i = 0; i < 10; i++) {
      settings.addRecentSearch('q$i');
    }
    settings.addRecentSearch('q5');
    expect(settings.recentSearches.first, 'q5');
    expect(settings.recentSearches.length, 8);
    expect(settings.recentSearches.where((q) => q == 'q5').length, 1);
    settings.clearRecentSearches();
    expect(settings.recentSearches, isEmpty);
  });

  test('welcome screens show only once', () async {
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs, initialLanguage: 'ar');
    expect(settings.seenOnboarding, isFalse);
    settings.markOnboardingSeen();
    expect(AppSettings(prefs, initialLanguage: 'ar').seenOnboarding, isTrue);
  });

  test('off-route distance is measured to the line, not just its corners', () {
    final route = [LatLng(32.0, 36.0), LatLng(32.0, 36.01)]; // ~945 m east-west line
    expect(distanceToRoute(LatLng(32.0, 36.005), route), lessThan(1)); // on the line
    expect(distanceToRoute(LatLng(32.001, 36.005), route), closeTo(111, 2)); // ~111 m north
  });
}
