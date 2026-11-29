import 'package:geocoding/geocoding.dart' as geocoding;
import 'package:geolocator/geolocator.dart';

class LocationService {
  // geocoding v5 moved from top-level functions to an instance-based API
  // (Geocoding().placemarkFromCoordinates(...)) — this instance is reused
  // across calls instead of constructing a new one each time.
  static final geocoding.Geocoding _geocoder = geocoding.Geocoding();

  static Future<Position?> getLocation({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    try {
      // Check if location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        return null;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }

      // Fast location lookup: use cached position first (0ms)
      try {
        final lastKnown = await Geolocator.getLastKnownPosition();
        if (lastKnown != null) return lastKnown;
      } catch (_) {}

      // Fallback to active position query using standard LocationSettings
      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: timeout,
        ),
      );
    } catch (_) {
      try {
        return await Geolocator.getLastKnownPosition();
      } catch (_) {
        return null;
      }
    }
  }

  /// Resolves a device position into a short, human-readable place name
  /// (e.g. "Iowa, United States") for display — used by the profile screen
  /// to auto-fill location instead of asking the farmer to type it in.
  /// Returns null if reverse geocoding fails or yields nothing usable.
  static Future<String?> getPlaceName(Position position) async {
    try {
      final placemarks = await _geocoder.placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );
      if (placemarks.isEmpty) return null;

      final place = placemarks.first;
      // Prefer state/province; fall back to city if that's unavailable
      // (some regions don't return an administrativeArea).
      final region = (place.administrativeArea?.isNotEmpty ?? false)
          ? place.administrativeArea!
          : (place.locality ?? place.subAdministrativeArea ?? '');
      final country = place.country ?? '';

      final parts = [region, country].where((s) => s.isNotEmpty);
      final label = parts.join(', ');
      return label.isNotEmpty ? label : null;
    } catch (_) {
      // Reverse geocoding can fail (no network, unsupported platform,
      // etc.) — treat it the same as "couldn't detect" rather than crash.
      return null;
    }
  }

  /// Convenience wrapper: fetches the current position and resolves it
  /// straight to a display-ready place name in one call.
  static Future<String?> getCurrentPlaceName() async {
    final position = await getLocation();
    if (position == null) return null;
    return getPlaceName(position);
  }
}