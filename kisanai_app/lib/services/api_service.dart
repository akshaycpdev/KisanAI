import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'backend_exception.dart';

class ApiService {
  /// Kept for backwards compatibility with any code that referenced this
  /// directly. Prefer ApiConfig.baseUrl going forward.
  static const String baseUrl = ApiConfig.baseUrl;

  /// Backend only accepts image/jpeg, image/png, image/webp, image/jpg.
  /// `http.MultipartFile.fromPath` normally guesses the Content-Type from
  /// the file's extension - but files from image_picker (especially camera
  /// captures) often sit at a cache path with no recognizable extension,
  /// so the guess falls back to "application/octet-stream" and the
  /// backend rejects the upload with a 415. Forcing a known-good filename
  /// here ensures a correct, allowed Content-Type is always sent.
  static String _uploadFilename(String path) {
    final lower = path.toLowerCase();
    if (lower.endsWith(".png")) return "upload.png";
    if (lower.endsWith(".webp")) return "upload.webp";
    // image_picker defaults to JPEG output on both Android and iOS when
    // imageQuality is set (as plant_scan_screen.dart does), so this is a
    // safe default for anything else, including extension-less cache paths.
    return "upload.jpg";
  }

  static Future<Map<String, dynamic>> predict(String imagePath) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse(ApiConfig.predictEndpoint),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        "file",
        imagePath,
        filename: _uploadFilename(imagePath),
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
          .timeout(const Duration(seconds: 40));
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
