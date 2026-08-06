import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/fertilizer_recommendation_model.dart';
import 'backend_exception.dart';

/// Talks to POST /fertilizer/recommend on the KISANAI backend.
class FertilizerService {
  static Future<FertilizerRecommendationModel> recommend({
    required String crop,
    required String disease,
    required String soil,
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.fertilizerRecommendEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "crop": crop,
        "disease": disease,
        "soil": soil,
      }),
    ));

    if (response.statusCode == 200) {
      return FertilizerRecommendationModel.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to fetch fertilizer recommendation: ${response.body}");
  }
}
