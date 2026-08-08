import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../models/weather_model.dart';

class WeatherService {
  static String get _apiKey =>
      dotenv.isInitialized ? (dotenv.env['OPENWEATHER_API_KEY'] ?? '') : '';

  static Future<WeatherModel?> getWeather(
    double latitude,
    double longitude,
  ) async {
    if (!dotenv.isInitialized) {
      throw Exception(
        'Weather isn\'t configured yet — missing .env file. Add a .env '
        'with OPENWEATHER_API_KEY at the project root and restart the app.',
      );
    }

    if (_apiKey.isEmpty) {
      throw Exception('OPENWEATHER_API_KEY is missing — check your .env file');
    }

    final url =
        "https://api.openweathermap.org/data/2.5/weather"
        "?lat=$latitude"
        "&lon=$longitude"
        "&units=metric"
        "&appid=$_apiKey";

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      return WeatherModel.fromJson(jsonDecode(response.body));
    }

    if (response.statusCode == 401) {
      throw Exception(
        'OpenWeather rejected the API key (401). If you just created it, '
        'it can take up to 2 hours to activate — try again shortly.',
      );
    }

    throw Exception('OpenWeather returned ${response.statusCode}: ${response.body}');
  }
}