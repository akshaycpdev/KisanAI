import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'backend_exception.dart';

class ApiService {
  /// Kept for backwards compatibility with any code that referenced this
  /// directly. Prefer ApiConfig.baseUrl going forward.
  static const String baseUrl = ApiConfig.baseUrl;

  static Future<Map<String, dynamic>> predict(String imagePath) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse(ApiConfig.predictEndpoint),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        "file",
        imagePath,
      ),
    );

    // Plant-disease detection only runs on the backend's ML model, so if the
    // backend is off there is no local fallback for this call — surface a
    // clear, actionable message instead of a raw socket/timeout error.
    var response = await guardedHttpStream(() => request.send());

    var body = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      return jsonDecode(body);
    } else {
      throw Exception(body);
    }
  }

  /// Simple connectivity check against GET /health.
  static Future<bool> checkHealth() async {
    try {
      final response = await http
          .get(Uri.parse(ApiConfig.healthEndpoint))
          .timeout(const Duration(seconds: 5));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
