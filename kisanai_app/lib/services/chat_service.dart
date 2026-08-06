import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'backend_exception.dart';

class ChatService {
  static Future<String> sendMessage({
    required String message,
    required String language,
    String? crop,
    String? disease,
    double? confidence,
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.chatEndpoint),
      headers: {
        "Content-Type": "application/json",
      },
      body: jsonEncode({
        "message": message,
        "language": language,
        "crop": crop,
        "disease": disease,
        "confidence": confidence,
      }),
    ));

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["response"];
    } else {
      throw Exception(
        "Failed to get response: ${response.body}",
      );
    }
  }
}
