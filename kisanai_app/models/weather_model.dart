class WeatherModel {
  final double temperature;
  final int humidity;
  final String condition;
  final String description;

  WeatherModel({
    required this.temperature,
    required this.humidity,
    required this.condition,
    required this.description,
  });

  factory WeatherModel.fromJson(Map<String, dynamic> json) {
    return WeatherModel(
      temperature: (json["main"]["temp"] as num).toDouble(),
      humidity: json["main"]["humidity"],
      condition: json["weather"][0]["main"],
      description: json["weather"][0]["description"],
    );
  }
}