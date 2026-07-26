import 'dart:convert';
import 'package:http/http.dart' as http;

class ChatService {
  static const String baseUrl = "http://127.0.0.1:8000";
  // For Android Emulator use:
  // static const String baseUrl = "http://10.0.2.2:8000";

  static Future<String> sendMessage({
    required String message,
    required String language,
    String? crop,
    String? disease,
    double? confidence,
  }) async {
    final response = await http.post(
      Uri.parse("$baseUrl/chat"),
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
    );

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