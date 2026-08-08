import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/weather_model.dart';

class WeatherService {
  // OpenWeatherMap free-tier key — same value that was in .env
  // Using it directly here avoids the flutter_dotenv NotInitializedError
  // that occurs when dotenv.load() is not called before the first widget build.
  static const String _apiKey = '05bbfd45ed0a4c131d35da6271f0264c';

  static Future<WeatherModel?> getWeather(
    double latitude,
    double longitude,
  ) async {
    if (_apiKey.isEmpty) {
      throw Exception('OPENWEATHER_API_KEY is not set in weather_service.dart');
    }

    final url =
        'https://api.openweathermap.org/data/2.5/weather'
        '?lat=$latitude'
        '&lon=$longitude'
        '&units=metric'
        '&appid=$_apiKey';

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