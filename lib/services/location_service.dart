// GPS auto-detect for the Location picker.
//
// The detect flow never throws to the UI: every outcome — found,
// GPS off, permission denied (once or forever), any other failure —
// comes back as a [LocationDetectResult] the screen can show in
// Burmese and let the user keep picking by hand.
//
// The [LocationProvider] abstraction keeps the geolocator calls
// behind an interface so tests can use [FakeLocationProvider]
// (see test/location_test.dart) instead of a real GPS fix.

import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';

import '../data/myanmar_locations.dart';

/// The nearest town to [lat]/[lng], by haversine distance.
///
/// Every entry in [myanmarLocations] is a candidate; the list is
/// small (~100 towns) so a straight scan is plenty fast.
MyanmarLocation nearestLocation(double lat, double lng) {
  MyanmarLocation best = myanmarLocations.first;
  var bestKm = double.infinity;
  for (final loc in myanmarLocations) {
    final km = _haversineKm(lat, lng, loc.lat, loc.lng);
    if (km < bestKm) {
      bestKm = km;
      best = loc;
    }
  }
  return best;
}

/// Haversine distance in kilometres between two coordinates.
double _haversineKm(double lat1, double lng1, double lat2, double lng2) {
  const earthRadiusKm = 6371.0;
  final dLat = _toRadians(lat2 - lat1);
  final dLng = _toRadians(lng2 - lng1);
  final a =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(_toRadians(lat1)) *
          math.cos(_toRadians(lat2)) *
          math.sin(dLng / 2) *
          math.sin(dLng / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

double _toRadians(double degrees) => degrees * math.pi / 180;

/// What the phone's location permission looks like, in our own words
/// (not geolocator's enum, so fakes don't need the package's types).
enum LocationPermissionState {
  /// Granted (while in use or always).
  granted,

  /// Denied once — asking again is still allowed.
  denied,

  /// Denied forever — the user must enable it in the phone's Settings.
  deniedForever,
}

/// The GPS calls the detect flow needs, behind an interface so tests
/// can fake them. The real implementation talks to geolocator.
abstract class LocationProvider {
  /// Whether the phone's location service (GPS) is switched on.
  Future<bool> isServiceEnabled();

  /// The current permission state, without prompting.
  Future<LocationPermissionState> checkPermission();

  /// Ask the user for permission (shows the system dialog).
  Future<LocationPermissionState> requestPermission();

  /// One current position fix: (latitude, longitude).
  Future<(double lat, double lng)> getCurrentPosition();
}

/// The real [LocationProvider], backed by the geolocator package.
class GeolocatorLocationProvider implements LocationProvider {
  const GeolocatorLocationProvider();

  @override
  Future<bool> isServiceEnabled() => Geolocator.isLocationServiceEnabled();

  @override
  Future<LocationPermissionState> checkPermission() async {
    return _mapPermission(await Geolocator.checkPermission());
  }

  @override
  Future<LocationPermissionState> requestPermission() async {
    return _mapPermission(await Geolocator.requestPermission());
  }

  @override
  Future<(double lat, double lng)> getCurrentPosition() async {
    final position = await Geolocator.getCurrentPosition();
    return (position.latitude, position.longitude);
  }

  LocationPermissionState _mapPermission(LocationPermission permission) {
    switch (permission) {
      case LocationPermission.always:
      case LocationPermission.whileInUse:
        return LocationPermissionState.granted;
      case LocationPermission.denied:
        return LocationPermissionState.denied;
      case LocationPermission.deniedForever:
        return LocationPermissionState.deniedForever;
      case LocationPermission.unableToDetermine:
        // The OS could not say: treat it as denied, so the screen
        // explains it instead of crashing on an unknown state.
        return LocationPermissionState.denied;
    }
  }
}

/// A fake [LocationProvider] for tests: every step is scripted, so
/// the detect flow can be driven through each outcome without a GPS.
class FakeLocationProvider implements LocationProvider {
  FakeLocationProvider({
    this.serviceEnabled = true,
    this.permission = LocationPermissionState.granted,
    this.requestResult = LocationPermissionState.granted,
    this.position = (16.84, 96.17),
    this.throwOnPosition = false,
  });

  /// What [isServiceEnabled] answers.
  bool serviceEnabled;

  /// What [checkPermission] answers.
  LocationPermissionState permission;

  /// What [requestPermission] answers.
  LocationPermissionState requestResult;

  /// What [getCurrentPosition] answers.
  (double lat, double lng) position;

  /// When true, [getCurrentPosition] throws (simulates a GPS failure).
  bool throwOnPosition;

  @override
  Future<bool> isServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermissionState> checkPermission() async => permission;

  @override
  Future<LocationPermissionState> requestPermission() async {
    permission = requestResult;
    return requestResult;
  }

  @override
  Future<(double lat, double lng)> getCurrentPosition() async {
    if (throwOnPosition) throw Exception('GPS fix failed');
    return position;
  }
}

/// The outcome of one auto-detect attempt. Sealed so the screen must
/// handle every case — there is no "throw" outcome.
sealed class LocationDetectResult {
  const LocationDetectResult();
}

/// GPS worked: [location] is the nearest town, [distanceKm] how far
/// the fix was from it.
class LocationFound extends LocationDetectResult {
  const LocationFound({required this.location, required this.distanceKm});

  final MyanmarLocation location;
  final double distanceKm;
}

/// The phone's location service (GPS) is switched off.
class LocationServiceDisabled extends LocationDetectResult {
  const LocationServiceDisabled();
}

/// The user denied the permission (and it can still be asked again).
class LocationPermissionDenied extends LocationDetectResult {
  const LocationPermissionDenied();
}

/// The user denied the permission forever — only the phone's Settings
/// app can turn it back on.
class LocationPermissionDeniedForever extends LocationDetectResult {
  const LocationPermissionDeniedForever();
}

/// Anything else went wrong (no fix, timeout, platform error...).
/// [message] is the raw error, for logs only — the screen shows its
/// own Burmese wording, never this string.
class LocationDetectError extends LocationDetectResult {
  const LocationDetectError(this.message);

  final String message;
}

/// Runs the detect flow against a [LocationProvider]:
/// GPS service on → permission (ask if needed) → current position →
/// nearest town. Never throws — every failure becomes a result.
class LocationDetector {
  const LocationDetector({this.provider = const GeolocatorLocationProvider()});

  final LocationProvider provider;

  Future<LocationDetectResult> detect() async {
    try {
      if (!await provider.isServiceEnabled()) {
        return const LocationServiceDisabled();
      }
      var permission = await provider.checkPermission();
      if (permission == LocationPermissionState.denied) {
        permission = await provider.requestPermission();
      }
      switch (permission) {
        case LocationPermissionState.denied:
          return const LocationPermissionDenied();
        case LocationPermissionState.deniedForever:
          return const LocationPermissionDeniedForever();
        case LocationPermissionState.granted:
          break;
      }
      final (lat, lng) = await provider.getCurrentPosition();
      final location = nearestLocation(lat, lng);
      return LocationFound(
        location: location,
        distanceKm: _haversineKm(lat, lng, location.lat, location.lng),
      );
    } catch (e) {
      return LocationDetectError('$e');
    }
  }
}
