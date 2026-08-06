import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/scheme_model.dart';
import 'backend_exception.dart';

/// Talks to GET /schemes and POST /schemes/recommend on the KISANAI backend.
class SchemeService {
  /// If [search] is empty, returns every scheme; otherwise the backend
  /// filters by name/description containing [search].
  static Future<List<SchemeModel>> getSchemes({String search = ""}) async {
    final uri = Uri.parse(ApiConfig.schemesEndpoint).replace(
      queryParameters: search.isNotEmpty ? {"search": search} : null,
    );

    final response = await guardedHttp(() => http.get(uri));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => SchemeModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception("Failed to fetch schemes: ${response.body}");
  }

  static Future<List<SchemeModel>> recommend({
    required String crop,
    required String state,
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.schemesRecommendEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({"crop": crop, "state": state}),
    ));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as List<dynamic>;
      return data
          .map((e) => SchemeModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    throw Exception("Failed to fetch scheme recommendations: ${response.body}");
  }
}
