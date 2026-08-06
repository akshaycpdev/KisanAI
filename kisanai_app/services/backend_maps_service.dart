import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/maps_model.dart';
import 'backend_exception.dart';

/// Talks to POST /maps/geocode and POST /maps/nearby-shops on the KISANAI
/// backend. Unlike [MapService] (which just opens an external Google Maps
/// search), this returns structured data you can render in-app — e.g. a
/// list of nearby fertilizer/agri shops with names, ratings and distance.
class BackendMapsService {
  static Future<GeocodeResult> geocode(String address) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.mapsGeocodeEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"address": address}),
    ));

    if (response.statusCode == 200) {
      return GeocodeResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to geocode address: ${response.body}");
  }

  static Future<NearbyShopsResult> nearbyShops({
    required double latitude,
    required double longitude,
    int radiusM = 5000,
    String keyword = "fertilizer shop",
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.mapsNearbyShopsEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "latitude": latitude,
        "longitude": longitude,
        "radius_m": radiusM,
        "keyword": keyword,
      }),
    ));

    if (response.statusCode == 200) {
      return NearbyShopsResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to fetch nearby shops: ${response.body}");
  }
}
