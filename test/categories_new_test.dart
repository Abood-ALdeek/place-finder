import 'package:flutter_test/flutter_test.dart';
import 'package:place_finder/data/categories.dart';

void main() {
  test('new categories exist with unique ids', () {
    for (final id in [
      'carpet', 'mobile', 'shoes', 'toys', 'nursery', 'spices', 'car_parts', 'tires', 'car_rental',
      'beauty_salon', 'tailor', 'photo_studio', 'water', 'kindergarten',
    ]) {
      expect(categoryById(id), isNotNull, reason: id);
    }
    final ids = categories.map((c) => c.id).toList();
    expect(ids.toSet().length, ids.length);
  });

  test('typed words find the right category', () {
    expect(searchCategories('سجاد').map((c) => c.id), contains('carpet'));
    expect(searchCategories('محمص').map((c) => c.id), contains('roastery'));
    expect(searchCategories('خلويات').map((c) => c.id), contains('mobile'));
    expect(searchCategories('بنشر').map((c) => c.id), contains('tires'));
    expect(searchCategories('روضة').map((c) => c.id), contains('kindergarten'));
  });

  test('roasteries search by the word TomTom knows, and by food shops', () {
    final r = categoryById('roastery')!;
    expect(r.queryAr, 'محمص');
    expect(r.extraWords, contains('محامص'));
    expect(r.tomtomExtra, contains('food shops'));
    expect(r.tomtomQuery, isEmpty); // TomTom's "nuts" category is empty in Jordan
  });
}
