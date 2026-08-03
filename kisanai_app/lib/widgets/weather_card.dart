import 'package:flutter/material.dart';

class WeatherCard extends StatelessWidget {
  final double temperature;
  final int humidity;
  final String condition;

  const WeatherCard({
    super.key,
    required this.temperature,
    required this.humidity,
    required this.condition,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [
            Color(0xff66BB6A),
            Color(0xff2E7D32),
          ],
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.wb_sunny,
            color: Colors.white,
            size: 50,
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${temperature.toStringAsFixed(1)}°C",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  condition,
                  style: const TextStyle(color: Colors.white70),
                ),
                Text(
                  "Humidity $humidity%",
                  style: const TextStyle(color: Colors.white70),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}