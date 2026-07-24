import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

class WeatherService {
  // Replace with your own OpenWeather API key
  static const String apiKey = "05bbfd45ed0a4c131d35da6271f0264c";

  static Future<WeatherModel?> getWeather(
    double latitude,
    double longitude,
  ) async {
    final url =
        "https://api.openweathermap.org/data/2.5/weather"
        "?lat=$latitude"
        "&lon=$longitude"
        "&units=metric"
        "&appid=$apiKey";

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      return WeatherModel.fromJson(
        jsonDecode(response.body),
      );
    }

    return null;
  }
}