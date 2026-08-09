import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/satellite_model.dart';
import 'backend_exception.dart';

/// Talks to GET/POST /satellite/polygons and POST /satellite/imagery on the
/// KISANAI backend (which itself proxies the Agromonitoring API).
///
/// Fix 2 & 3: every call now includes the farmer's user_id so polygons are
/// saved per-farmer and fetched per-farmer — not shared across all users.
class SatelliteService {
  /// Fix 3 — fetch ONLY this farmer's registered fields.
  static Future<List<SatellitePolygon>> listPolygons({
    required String userId,
  }) async {
    final uri = Uri.parse(ApiConfig.satellitePolygonsEndpoint)
        .replace(queryParameters: {"user_id": userId});

    final response = await guardedHttp(() => http.get(uri));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => SatellitePolygon.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception("Failed to fetch fields: ${response.body}");
  }

  /// Fix 2 — registers a new field boundary linked to this farmer's account.
  /// [coordinates] is a closed ring of [longitude, latitude] pairs.
  static Future<SatellitePolygon> createPolygon({
    required String userId,
    required String name,
    required List<List<double>> coordinates,
  }) async {
    final response = await guardedHttp(() => http.post(
          Uri.parse(ApiConfig.satellitePolygonsEndpoint),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "user_id": userId,
            "name": name,
            "coordinates": coordinates,
          }),
        ));

    if (response.statusCode == 200) {
      return SatellitePolygon.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to create field: ${response.body}");
  }

  /// Recent satellite imagery for a field. Defaults to the last 30 days.
  ///
  /// [userId] is required — the backend uses it to verify this polygon
  /// actually belongs to the requesting farmer before fetching imagery for
  /// it (see api/satellite_api.py `get_imagery`).
  static Future<SatelliteImagerySearchResult> getImagery({
    required String userId,
    required String polygonId,
    int? start,
    int? end,
  }) async {
    final now = DateTime.now();
    final endTs = end ?? (now.millisecondsSinceEpoch ~/ 1000);
    final startTs = start ??
        (now
                .subtract(const Duration(days: 30))
                .millisecondsSinceEpoch ~/
            1000);

    final response = await guardedHttp(() => http.post(
          Uri.parse(ApiConfig.satelliteImageryEndpoint),
          headers: {"Content-Type": "application/json"},
          body: jsonEncode({
            "user_id": userId,
            "polygon_id": polygonId,
            "start": startTs,
            "end": endTs,
          }),
        ));

    if (response.statusCode == 200) {
      return SatelliteImagerySearchResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to fetch imagery: ${response.body}");
  }
}
