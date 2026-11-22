import 'dart:math' as math;

import '../data/categories.dart';
import '../utils/opening_hours.dart';

/// Straight-line distance in meters between two coordinates.
double distanceMeters(double lat1, double lng1, double lat2, double lng2) {
  const r = 6371000.0;
  double rad(double d) => d * math.pi / 180;
  final dLat = rad(lat2 - lat1);
  final dLng = rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(rad(lat1)) * math.cos(rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * r * math.asin(math.sqrt(a));
}

/// A place from Geoapify (OpenStreetMap data).
class Place {
  const Place({
    required this.id,
    required this.lat,
    required this.lng,
    required this.distance,
    this.nameAr,
    this.nameEn,
    this.category,
    this.categories = const [],
    this.address,
    this.phone,
    this.website,
    this.openingHours,
  });

  final String id;
  final double lat;
  final double lng;

  /// Meters from the user (or from the search center without a GPS fix).
  final double distance;
  final String? nameAr;
  final String? nameEn;
  final Category? category;
  final List<String> categories;
  final String? address;
  final String? phone;
  final String? website;

  /// OpenStreetMap opening hours, e.g. "Mo-Sa 09:00-23:00".
  final String? openingHours;

  bool get hasName => nameAr != null || nameEn != null;

  /// Open right now? Null when the hours are unknown or unreadable.
  bool? get openNow => openingHours == null ? null : isOpenAt(openingHours!, DateTime.now());

  /// The same place shown under [c].
  Place withCategory(Category c) => Place(
        id: id,
        lat: lat,
        lng: lng,
        distance: distance,
        nameAr: nameAr,
        nameEn: nameEn,
        category: c,
        categories: categories,
        address: address,
        phone: phone,
        website: website,
        openingHours: openingHours,
      );

  /// This place with gaps (phone, website, hours, address) filled from
  /// [other], a record of the same place from another source.
  Place enrichedWith(Place other) => Place(
        id: id,
        lat: lat,
        lng: lng,
        distance: distance,
        nameAr: nameAr ?? other.nameAr,
        nameEn: nameEn ?? other.nameEn,
        category: category ?? other.category,
        categories: categories,
        address: address ?? other.address,
        phone: phone ?? other.phone,
        website: website ?? other.website,
        openingHours: openingHours ?? other.openingHours,
      );

  /// The name in the app language, or the category for unnamed places.
  String title(bool arabic) =>
      (arabic ? nameAr ?? nameEn : nameEn ?? nameAr) ??
      category?.label(arabic) ??
      (arabic ? 'مكان' : 'Place');

  String subtitle(bool arabic) => category?.label(arabic) ?? '';

  /// Saved form (favorites). Distance is not stored; it is worked out again
  /// from wherever the user is when the place is shown.
  Map<String, dynamic> toJson() => {
        'id': id,
        'lat': lat,
        'lng': lng,
        if (nameAr != null) 'nameAr': nameAr,
        if (nameEn != null) 'nameEn': nameEn,
        if (category != null) 'category': category!.id,
        if (address != null) 'address': address,
        if (phone != null) 'phone': phone,
        if (website != null) 'website': website,
        if (openingHours != null) 'hours': openingHours,
      };

  factory Place.fromJson(Map<String, dynamic> j, {double? fromLat, double? fromLng}) {
    final lat = (j['lat'] as num).toDouble();
    final lng = (j['lng'] as num).toDouble();
    return Place(
      id: j['id'] as String,
      lat: lat,
      lng: lng,
      distance: fromLat == null || fromLng == null ? 0 : distanceMeters(fromLat, fromLng, lat, lng),
      nameAr: j['nameAr'] as String?,
      nameEn: j['nameEn'] as String?,
      category: j['category'] == null ? null : categoryById(j['category'] as String),
      address: j['address'] as String?,
      phone: j['phone'] as String?,
      website: j['website'] as String?,
      openingHours: j['hours'] as String?,
    );
  }

  /// Builds a place from Geoapify `properties` (Places API feature, or a
  /// Geocoding result in `format=json`).
  factory Place.fromGeoapify(
    Map<String, dynamic> p, {
    Category? category,
    required double fromLat,
    required double fromLng,
  }) {
    final lat = (p['lat'] as num?)?.toDouble() ?? 0;
    final lng = (p['lon'] as num?)?.toDouble() ?? 0;
    final raw = ((p['datasource'] as Map<String, dynamic>?)?['raw'] as Map<String, dynamic>?) ?? const {};
    final intl = (p['name_international'] as Map<String, dynamic>?) ?? const {};
    final contact = (p['contact'] as Map<String, dynamic>?) ?? const {};
    final cats = (p['categories'] as List?)?.cast<String>() ?? const <String>[];

    String? clean(Object? v) {
      final s = v?.toString().split(';').first.trim();
      return (s == null || s.isEmpty) ? null : s;
    }

    final name = clean(p['name']);
    return Place(
      id: (p['place_id'] ?? '$lat,$lng').toString(),
      lat: lat,
      lng: lng,
      distance: distanceMeters(fromLat, fromLng, lat, lng),
      nameAr: clean(intl['ar']) ?? clean(raw['name:ar']) ?? name,
      nameEn: clean(intl['en']) ?? clean(raw['name:en']) ?? name,
      category: category ?? categoryForGeo(cats),
      categories: cats,
      address: clean(p['address_line2']) ?? clean(p['formatted']),
      phone: clean(contact['phone']) ?? clean(raw['phone']) ?? clean(raw['contact:phone']),
      website: clean(p['website']) ?? clean(raw['website']) ?? clean(raw['contact:website']),
      openingHours: clean(p['opening_hours']) ?? clean(raw['opening_hours']),
    );
  }
}
