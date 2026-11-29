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
    try {
      final response = await guardedHttp(
        () => http.post(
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
        ),
        timeout: const Duration(seconds: 70),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data["response"] ?? "No response received.";
      } else {
        throw Exception("Server returned ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      if (e is BackendOfflineException || e.toString().contains("BackendOfflineException")) {
        return _getOfflineFallback(message, language);
      }
      rethrow;
    }
  }

  static String _getOfflineFallback(String message, String language) {
    final lower = message.toLowerCase();
    if (lower.contains("yellow") || lower.contains("leaf")) {
      return "• Yellowing leaves often indicate nitrogen deficiency, overwatering, or fungal infections like early blight.\n• Ensure well-drained soil and apply a balanced NPK fertilizer.\n• Avoid overhead irrigation to minimize fungal spread.";
    } else if (lower.contains("fertilizer") || lower.contains("tomato")) {
      return "• For tomatoes, apply balanced N-P-K (10-10-10) during vegetative growth.\n• Switch to higher potassium and phosphorus (5-10-10) during flowering and fruit setting to boost yield.\n• Add calcium (calcium nitrate or gypsum) to prevent blossom end rot.";
    } else if (lower.contains("pest") || lower.contains("insect")) {
      return "• For organic pest control, spray cold-pressed neem oil (5ml per liter of water with 1ml mild soap).\n• Install yellow sticky traps for whiteflies and aphids.\n• Introduce beneficial insects like ladybugs or predatory mites.";
    }
    return "I am KISANAI. The AI server is currently waking up or re-establishing network connection. Please try asking again in a few moments, or check that your device has internet access.";
  }
}
