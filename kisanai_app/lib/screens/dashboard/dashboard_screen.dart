import 'package:flutter/material.dart';

import '../../models/weather_model.dart';
import '../../models/disease_risk_model.dart';
import '../../services/weather_service.dart';
import '../../services/location_service.dart';
import '../../services/disease_risk_service.dart';
import '../home/home_screen.dart';
import '../market/market_screen.dart';
import '../shops/nearby_shops_map_screen.dart';
import '../chat/chat_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  WeatherModel? weather;
  DiseaseRiskModel? diseaseRisk;
  bool loadingWeather = true;
  String? weatherError;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  /// Returns a greeting based on the actual current time of day.
  /// Morning (5-12), Afternoon (12-17), Evening (17-24), then wraps back
  /// to "Good Morning" again from midnight until 5am.
  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) return "Good Morning";
    if (hour >= 12 && hour < 17) return "Good Afternoon";
    if (hour >= 17 && hour < 24) return "Good Evening";
    return "Good Morning"; // hour is 0-4 (past midnight)
  }

  Future<void> _loadWeather() async {
    setState(() {
      loadingWeather = true;
      weatherError = null;
    });

    try {
      final location = await LocationService.getLocation();

      if (location == null) {
        setState(() {
          weatherError = "Could not get your location.";
          loadingWeather = false;
        });
        return;
      }

      final result = await WeatherService.getWeather(
        location.latitude,
        location.longitude,
      );

      if (result == null) {
        setState(() {
          weatherError = "Could not load live weather right now.";
          loadingWeather = false;
        });
        return;
      }

      setState(() {
        weather = result;
        diseaseRisk = DiseaseRiskService.calculate(
          temperature: result.temperature,
          humidity: result.humidity,
        );
        loadingWeather = false;
      });
    } catch (e) {
      setState(() {
        weatherError = "Something went wrong loading weather.";
        loadingWeather = false;
      });
    }
  }

  IconData _iconForCondition(String condition) {
    final c = condition.toLowerCase();
    if (c.contains("rain")) return Icons.water_drop;
    if (c.contains("cloud")) return Icons.cloud;
    if (c.contains("storm") || c.contains("thunder")) return Icons.thunderstorm;
    if (c.contains("snow")) return Icons.ac_unit;
    if (c.contains("clear") || c.contains("sun")) return Icons.wb_sunny;
    return Icons.wb_sunny;
  }

  void _goTo(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.black,
        title: const Text(
          "KISANAI",
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.notifications_none),
            onPressed: () {
              // TODO: wire up notifications screen
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadWeather,
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          children: [
            Text(
              "$_greeting, Farmer",
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),

            _weatherCard(),

            if (diseaseRisk != null && diseaseRisk!.level.contains("HIGH")) ...[
              const SizedBox(height: 16),
              _riskBanner(diseaseRisk!),
            ],

            const SizedBox(height: 24),
            const Text(
              "Quick Actions",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.4,
              children: [
                _quickAction(
                  icon: Icons.qr_code_scanner,
                  label: "Scan Plant",
                  filled: true,
                  onTap: () => _goTo(const HomeScreen()),
                ),
                _quickAction(
                  icon: Icons.smart_toy_outlined,
                  label: "AI Assistant",
                  onTap: () => _goTo(
                    const ChatScreen(crop: null, disease: null, confidence: null),
                  ),
                ),
                _quickAction(
                  icon: Icons.storefront_outlined,
                  label: "Market Prices",
                  onTap: () => _goTo(const MarketScreen()),
                ),
                _quickAction(
                  icon: Icons.map_outlined,
                  label: "Nearby Shops",
                  onTap: () => _goTo(const NearbyShopsMapScreen()),
                ),
                _quickAction(
                  icon: Icons.account_balance_outlined,
                  label: "Govt Schemes",
                  onTap: () {
                    // TODO: Navigator.push to your govt schemes screen
                  },
                ),
                _quickAction(
                  icon: Icons.water_drop_outlined,
                  label: "Fertilizer",
                  onTap: () {
                    // TODO: Navigator.push to your fertilizer screen
                  },
                ),
                _quickAction(
                  icon: Icons.lightbulb_outline,
                  label: "Recommendations",
                  onTap: () {
                    // TODO: Navigator.push to your recommendations screen
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _weatherCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: loadingWeather
          ? const SizedBox(
              height: 48,
              child: Center(child: CircularProgressIndicator()),
            )
          : weatherError != null
              ? Row(
                  children: [
                    const Icon(Icons.cloud_off, color: Colors.grey),
                    const SizedBox(width: 10),
                    Expanded(child: Text(weatherError!)),
                    TextButton(
                      onPressed: _loadWeather,
                      child: const Text("Retry"),
                    ),
                  ],
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          _iconForCondition(weather!.condition),
                          size: 32,
                          color: Colors.orange,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "${weather!.temperature.toStringAsFixed(0)}°C",
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              weather!.condition,
                              style: const TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Icon(Icons.water_drop, size: 18, color: Colors.blue),
                        const SizedBox(height: 4),
                        Text("Humidity\n${weather!.humidity}%",
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ],
                ),
    );
  }

  Widget _riskBanner(DiseaseRiskModel risk) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade100),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  risk.level,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Colors.red,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  risk.message,
                  style: const TextStyle(fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickAction({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool filled = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: filled ? Colors.green.shade800 : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: filled ? Colors.white : Colors.green.shade800,
              size: 26,
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: TextStyle(
                color: filled ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
