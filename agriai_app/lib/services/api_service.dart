import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Change this to your PC's IP address
  static const String baseUrl = "http://127.0.0.1:8000";

  static Future<Map<String, dynamic>> predict(String imagePath) async {
    var request = http.MultipartRequest(
      "POST",
      Uri.parse("$baseUrl/predict"),
    );

    request.files.add(
      await http.MultipartFile.fromPath(
        "file",
        imagePath,
      ),
    );

    var response = await request.send();

    var body = await response.stream.bytesToString();

    print("Status Code: ${response.statusCode}");
    print("Response Body: $body");

    if (response.statusCode == 200) {
      return jsonDecode(body);
    } else {
      throw Exception(body);
    }
  }
}