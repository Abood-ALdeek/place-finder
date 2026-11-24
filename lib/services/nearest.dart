import 'package:latlong2/latlong.dart';

import '../data/categories.dart';
import '../models/place.dart';
import 'places_service.dart';

/// The nearest place of [category] within [radiusMeters]. With [preferOpen],
/// a place that is open right now wins if it is at most 1.5 km further than
/// the nearest one; with [openOnly], closed or unknown places are skipped
/// when any open one exists.
Future<Place?> findNearest(
  PlacesService places,
  Category category,
  LatLng here, {
  required bool arabic,
  bool preferOpen = true,
  bool openOnly = false,
  int radiusMeters = 10000,
  bool fast = false,
}) async {
  final results = await places.searchCategory(
    category,
    lat: here.latitude,
    lng: here.longitude,
    radiusMeters: radiusMeters,
    arabic: arabic,
  );
  // "Nearest" means the one reached first by road, not as the crow flies.
  // Fast mode (emergencies): only the 12 closest, and never wait long.
  final timed = await places.withRoadTimes(
    results,
    lat: here.latitude,
    lng: here.longitude,
    limit: fast ? 12 : PlacesService.roadLimit,
    timeout: fast ? const Duration(seconds: 5) : const Duration(seconds: 15),
  );
  return pickNearest(timed, preferOpen: preferOpen, openOnly: openOnly);
}

/// Picks by time to reach (road time when known). An open place wins if it
/// takes at most 3 extra minutes to reach.
Place? pickNearest(List<Place> results, {bool preferOpen = true, bool openOnly = false}) {
  if (results.isEmpty) return null;
  final sorted = [...results]..sort((a, b) => a.reachSeconds.compareTo(b.reachSeconds));
  // Known-open first; otherwise places that are normally open at this hour.
  final known = sorted.where((p) => p.openStatus == OpenStatus.open).toList();
  final open = known.isNotEmpty ? known : sorted.where((p) => p.openStatus.maybeOpen).toList();
  if (openOnly && open.isNotEmpty) return open.first;
  if (preferOpen && open.isNotEmpty && open.first.reachSeconds < sorted.first.reachSeconds + 180) return open.first;
  return sorted.first;
}
