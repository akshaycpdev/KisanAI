import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/agri_shop_model.dart';

/// Finds nearby agriculture-related shops using OpenStreetMap data,
/// via the KISANAI backend's /maps/nearby-shops endpoint (rather than
/// calling the Overpass API directly from the device).
///
/// Why go through the backend instead of calling Overpass straight
/// from the phone:
///   - The backend caches results in memory (~6h), so most requests
///     never touch Overpass at all — fast, and immune to Overpass's
///     free-tier rate limits, which are easy to trip when many
///     devices (or repeated taps during testing/demos) hit it directly.
///   - If a live Overpass call ever does fail, the backend falls back
///     to serving its last-known-good cached data for that area
///     instead of erroring out.
///
/// Backend route: backend/services/maps_service.py -> MapsService.nearby_shops
class OsmShopsService {
  OsmShopsService._();

  /// Fetches nearby agriculture shops around [latitude]/[longitude]
  /// within a 50km radius (matches the backend's default).
  static Future<List<AgriShop>> findNearby({
    required double latitude,
    required double longitude,
    int minResults = 30, // kept for API compatibility; not used server-side
  }) async {
    final uri = Uri.parse(ApiConfig.mapsNearbyShopsEndpoint);

    http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {"Content-Type": "application/json"},
            body: jsonEncode({
              "latitude": latitude,
              "longitude": longitude,
              "radius_m": 50000,
              "keyword": "fertilizer shop",
            }),
          )
          .timeout(const Duration(seconds: 45));
    } catch (e) {
      throw Exception(
        "Can't reach the backend server. Make sure it's running and that this device can reach it, then try again.",
      );
    }

    if (response.statusCode != 200) {
      final body = jsonDecode(response.body) as Map<String, dynamic>?;
      final errorMsg = body?['error_message'] ?? 'Unknown error';
      throw Exception(
        "Couldn't load nearby shops. ${errorMsg}. Please try again in a few minutes.",
      );
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final shopsJson = (decoded["shops"] as List<dynamic>? ?? []);

    final shops = <AgriShop>[];
    for (final raw in shopsJson) {
      final map = raw as Map<String, dynamic>;

      final lat = (map["latitude"] as num?)?.toDouble();
      final lon = (map["longitude"] as num?)?.toDouble();
      if (lat == null || lon == null) continue;

      final name = map["name"]?.toString();
      if (name == null || name.isEmpty) continue;

      final distance = Geolocator.distanceBetween(latitude, longitude, lat, lon);

      shops.add(AgriShop(
        id: map["place_id"]?.toString() ?? "$lat,$lon",
        name: name,
        category: map["category"]?.toString() ?? "Agriculture Shop",
        latitude: lat,
        longitude: lon,
        distanceMeters: distance,
        address: map["address"]?.toString(),
        phone: map["phone"]?.toString(),
        openingHours: null,
      ));
    }

    shops.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return shops;
  }
}