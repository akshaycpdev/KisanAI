import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/satellite_model.dart';
import 'backend_exception.dart';

/// Talks to GET/POST /satellite/polygons and POST /satellite/imagery on the
/// KISANAI backend (which itself proxies the Agromonitoring API).
class SatelliteService {
  /// Fields (polygons) the farmer has already registered.
  static Future<List<SatellitePolygon>> listPolygons() async {
    final response = await guardedHttp(
        () => http.get(Uri.parse(ApiConfig.satellitePolygonsEndpoint)));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => SatellitePolygon.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception("Failed to fetch fields: ${response.body}");
  }

  /// Registers a new field boundary. [coordinates] is a closed ring of
  /// [longitude, latitude] pairs, e.g. the four corners of the field with
  /// the first point repeated at the end.
  static Future<SatellitePolygon> createPolygon({
    required String name,
    required List<List<double>> coordinates,
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.satellitePolygonsEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"name": name, "coordinates": coordinates}),
    ));

    if (response.statusCode == 200) {
      return SatellitePolygon.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to create field: ${response.body}");
  }

  /// Recent satellite imagery for a field. [start]/[end] are unix
  /// timestamps (seconds); defaults to the last 30 days.
  static Future<SatelliteImagerySearchResult> getImagery({
    required String polygonId,
    int? start,
    int? end,
  }) async {
    final now = DateTime.now();
    final endTs = end ?? (now.millisecondsSinceEpoch ~/ 1000);
    final startTs =
        start ?? (now.subtract(const Duration(days: 30)).millisecondsSinceEpoch ~/ 1000);

    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.satelliteImageryEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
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
