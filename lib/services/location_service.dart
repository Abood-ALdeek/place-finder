import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

enum LocationError { serviceDisabled, denied, deniedForever, unavailable }

class LocationResult {
  const LocationResult.ok(LatLng this.point) : error = null;
  const LocationResult.fail(LocationError this.error) : point = null;

  final LatLng? point;
  final LocationError? error;
}

/// The user's latest known position, shared by every screen.
final userLocation = ValueNotifier<LatLng?>(null);

class LocationService {
  /// Gets the position as fast as possible: the phone's last known fix is
  /// returned at once when it is recent, then a fresh GPS fix updates
  /// [userLocation] in the background.
  /// With [ask] false the permission dialog is never shown (used while the
  /// splash screen warms up, so the user is asked only once, on Home).
  Future<LocationResult> locate({bool ask = true}) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.fail(LocationError.serviceDisabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied && ask) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.fail(LocationError.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.fail(LocationError.denied);
      }

      final last = await Geolocator.getLastKnownPosition();
      if (last != null &&
          DateTime.now().difference(last.timestamp) < const Duration(minutes: 5)) {
        final quick = LatLng(last.latitude, last.longitude);
        userLocation.value = quick;
        _refresh(); // improve accuracy without making the user wait
        return LocationResult.ok(quick);
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 12),
        ),
      );
      final point = LatLng(pos.latitude, pos.longitude);
      userLocation.value = point;
      return LocationResult.ok(point);
    } catch (_) {
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          final point = LatLng(last.latitude, last.longitude);
          userLocation.value = point;
          return LocationResult.ok(point);
        }
      } catch (_) {}
      return const LocationResult.fail(LocationError.unavailable);
    }
  }

  Future<void> _refresh() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      userLocation.value = LatLng(pos.latitude, pos.longitude);
    } catch (_) {}
  }

  /// A fresh, precise GPS fix (never an old remembered one): listens for up
  /// to [wait] and keeps the most accurate reading, stopping early once it
  /// is within 25 m. Returns the point and its accuracy in metres.
  Future<(LatLng, double)?> precise({Duration wait = const Duration(seconds: 12)}) async {
    final r = await locate();
    if (r.point == null) return null;
    Position? best;
    try {
      await for (final pos in Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 0),
      ).timeout(wait, onTimeout: (sink) => sink.close())) {
        if (best == null || pos.accuracy < best.accuracy) best = pos;
        if (pos.accuracy <= 25) break;
      }
    } catch (_) {}
    if (best == null) return (r.point!, double.infinity);
    final point = LatLng(best.latitude, best.longitude);
    userLocation.value = point;
    return (point, best.accuracy);
  }

  /// Live position updates while guiding the user.
  Stream<Position> track() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.bestForNavigation,
          distanceFilter: 3,
        ),
      );

  /// The app's own settings page (where a blocked permission is allowed).
  Future<void> openSettings() => Geolocator.openAppSettings();

  /// The phone's Location settings (where location is switched on).
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  /// Opens whichever settings page fixes [error].
  Future<void> openFor(LocationError error) =>
      error == LocationError.serviceDisabled ? openLocationSettings() : openSettings();
}
