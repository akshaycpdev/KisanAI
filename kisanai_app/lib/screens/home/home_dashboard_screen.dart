import 'package:flutter/material.dart';

import '../../l10n/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';
import '../../widgets/guest_gate.dart';
import '../../scan/plant_scan_screen.dart';
import '../chat/chat_screen.dart';
import '../market/market_prices_screen.dart';
import '../../schemas/agricultural_schemes_screen.dart';
import '../fertilizer/fertilizer_recommendation_screen.dart';
import '../../satellite/satellite_monitoring_screen.dart';
import '../reports/reports_screen.dart';
import '../shops/nearby_shops_map_screen.dart';
import '../../models/weather_model.dart';
import '../../models/disease_risk_model.dart';
import '../../services/weather_service.dart';
import '../../services/location_service.dart';
import '../../services/disease_risk_service.dart';

/// Returns a greeting KEY based on the current time of day (translated via
/// context.tr in the widget that displays it):
///   5:00  -  11:59  -> Good Morning
///   12:00 -  16:59  -> Good Afternoon
///   17:00 -  23:59  -> Good Evening
///   00:00 -  4:59   -> Good Morning (wraps back around after midnight)
String _timeBasedGreetingKey() {
  final hour = DateTime.now().hour;
  if (hour >= 5 && hour < 12) return 'greeting_morning';
  if (hour >= 12 && hour < 17) return 'greeting_afternoon';
  if (hour >= 17 && hour < 24) return 'greeting_evening';
  return 'greeting_morning'; // hour is 0-4 (past midnight)
}

/// Maps an OpenWeather "condition" string (e.g. "Rain", "Clouds", "Clear")
/// to a representative icon.
IconData _iconForCondition(String condition) {
  final c = condition.toLowerCase();
  if (c.contains('rain') || c.contains('drizzle')) return Icons.water_drop;
  if (c.contains('cloud')) return Icons.cloud;
  if (c.contains('storm') || c.contains('thunder')) return Icons.thunderstorm;
  if (c.contains('snow')) return Icons.ac_unit;
  if (c.contains('mist') || c.contains('fog') || c.contains('haze')) return Icons.foggy;
  if (c.contains('clear') || c.contains('sun')) return Icons.wb_sunny;
  return Icons.wb_sunny;
}

/// Matches Stitch home_dashboard: weather widget, critical disease alert,
/// quick action grid, and recent activity feed.
class HomeDashboardScreen extends StatefulWidget {
  const HomeDashboardScreen({super.key});

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  WeatherModel? _weather;
  DiseaseRiskModel? _diseaseRisk;
  bool _loadingWeather = true;
  String? _weatherError;

  @override
  void initState() {
    super.initState();
    _loadWeather();
  }

  Future<void> _loadWeather() async {
    setState(() {
      _loadingWeather = true;
      _weatherError = null;
    });

    try {
      final location = await LocationService.getLocation();

      if (location == null) {
        setState(() {
          _weatherError =
              'Could not get your location. Enable location services and permissions, then pull to refresh.';
          _loadingWeather = false;
        });
        return;
      }

      final result = await WeatherService.getWeather(
        location.latitude,
        location.longitude,
      );

      if (result == null) {
        setState(() {
          _weatherError = 'Could not load live weather right now.';
          _loadingWeather = false;
        });
        return;
      }

      setState(() {
        _weather = result;
        _diseaseRisk = DiseaseRiskService.calculate(
          temperature: result.temperature,
          humidity: result.humidity,
        );
        _loadingWeather = false;
      });
    } catch (e) {
      setState(() {
        _weatherError = e.toString().replaceFirst('Exception: ', '');
        _loadingWeather = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: RefreshIndicator(
        onRefresh: _loadWeather,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${context.tr(_timeBasedGreetingKey())}, ${context.tr('common_farmer')}', style: AppTextStyles.titleLg()),
              const SizedBox(height: 12),
              _WeatherCard(
                weather: _weather,
                loading: _loadingWeather,
                error: _weatherError,
                onRetry: _loadWeather,
              ),
              if (_diseaseRisk != null && _diseaseRisk!.level.contains('HIGH')) ...[
                const SizedBox(height: 20),
                _AlertCard(diseaseRisk: _diseaseRisk!),
              ],
              const SizedBox(height: 24),
              Text(context.tr('dashboard_quick_actions'), style: AppTextStyles.titleLg()),
              const SizedBox(height: 12),
              _QuickActionsGrid(),
              const SizedBox(height: 24),
              Text(context.tr('dashboard_recent_activity'), style: AppTextStyles.titleLg()),
              const SizedBox(height: 12),
              _RecentScanCard(),
              const SizedBox(height: 12),
              _DailyTipCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
  final WeatherModel? weather;
  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  const _WeatherCard({
    required this.weather,
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: _buildContent(context),
    );
  }

  Widget _buildContent(BuildContext context) {
    if (loading) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
        ),
      );
    }

    if (error != null || weather == null) {
      return Row(
        children: [
          Expanded(
            child: Text(
              error ?? context.tr('weather_unavailable'),
              style: AppTextStyles.labelMd(),
            ),
          ),
          TextButton(onPressed: onRetry, child: Text(context.tr('common_retry'))),
        ],
      );
    }

    final w = weather!;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: const BoxDecoration(color: AppColors.secondaryContainer, shape: BoxShape.circle),
              child: Icon(_iconForCondition(w.condition), color: AppColors.onSecondaryContainer, size: 30),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${w.temperature.round()}°C', style: AppTextStyles.headlineLg().copyWith(fontSize: 24)),
                Text(w.condition, style: AppTextStyles.labelMd()),
              ],
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.only(left: 16),
          decoration: BoxDecoration(border: Border(left: BorderSide(color: AppColors.surfaceVariant))),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                children: [
                  const Icon(Icons.opacity, size: 16, color: AppColors.onSurfaceVariant),
                  const SizedBox(width: 4),
                  Text(context.tr('weather_humidity'), style: AppTextStyles.labelMd()),
                ],
              ),
              Text('${w.humidity}%', style: AppTextStyles.titleLg()),
            ],
          ),
        ),
      ],
    );
  }
}

class _AlertCard extends StatelessWidget {
  final DiseaseRiskModel diseaseRisk;

  const _AlertCard({required this.diseaseRisk});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.errorContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_rounded, color: AppColors.onErrorContainer),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${context.tr('disease_risk_high')} (${diseaseRisk.level})',
                    style: AppTextStyles.labelLg(color: AppColors.onErrorContainer).copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  diseaseRisk.message,
                  style: AppTextStyles.bodyMd(color: AppColors.onErrorContainer.withValues(alpha: 0.9)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionItem {
  final IconData icon;
  final String labelKey;
  final Color iconColor;
  final bool filled;
  final VoidCallback onTap;
  _ActionItem(this.icon, this.labelKey, this.iconColor, this.onTap, {this.filled = false});
}

class _QuickActionsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      _ActionItem(
  Icons.document_scanner_outlined,
  'action_scan_plant',
  AppColors.onPrimary,
  () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const GuestGate(featureLabelKey: 'action_scan_plant', child: PlantScanScreen()),
    ),
  ),
  filled: true,
),
      _ActionItem(Icons.smart_toy_outlined, 'action_ai_assistant', AppColors.primary,
          () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GuestGate(featureLabelKey: 'action_ai_assistant', child: ChatScreen()),
                ),
              )),
      _ActionItem(Icons.storefront_outlined, 'action_market_prices', AppColors.tertiary,
          () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GuestGate(featureLabelKey: 'action_market_prices', child: MarketPricesScreen()),
                ),
              )),
      _ActionItem(
  Icons.map_outlined,
  'action_nearby_shops',
  AppColors.tertiary,
  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NearbyShopsMapScreen())),
),
      _ActionItem(
  Icons.account_balance_outlined,
  'action_govt_schemes',
  AppColors.secondary,
  () => Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => const GuestGate(featureLabelKey: 'action_govt_schemes', child: AgriculturalSchemesScreen()),
    ),
  ),
),
      _ActionItem(Icons.water_drop_outlined, 'action_fertilizer', AppColors.onSurfaceVariant,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FertilizerRecommendationScreen()))),
      _ActionItem(Icons.psychology_outlined, 'action_recommendations', AppColors.primary,
          () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const GuestGate(featureLabelKey: 'action_recommendations', child: ChatScreen()),
                ),
              )),
      _ActionItem(
  Icons.satellite_alt_outlined,
  'action_satellite',
  AppColors.tertiary,
  () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SatelliteMonitoringScreen())),
),
      _ActionItem(Icons.assessment_outlined, 'action_reports', AppColors.onSurfaceVariant,
    () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ReportsScreen()))),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
      ),
      itemBuilder: (context, index) {
        final item = items[index];
        return Material(
          color: item.filled ? AppColors.primary : AppColors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: item.onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: item.filled ? null : Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(item.icon, size: 30, color: item.filled ? AppColors.onPrimary : item.iconColor),
                  Text(
                    context.tr(item.labelKey),
                    style: AppTextStyles.labelLg(color: item.filled ? AppColors.onPrimary : AppColors.onSurface),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RecentScanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          children: [
            Container(
              width: 100,
              color: AppColors.surfaceVariant,
              child: const Icon(Icons.grass, size: 36, color: AppColors.onSurfaceVariant),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(width: 8, height: 8, decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle)),
                        const SizedBox(width: 4),
                        Text('Scanned 2h ago', style: AppTextStyles.labelMd()),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('Rice Blast', style: AppTextStyles.titleLg()),
                    Text('Detected in Field Block A', style: AppTextStyles.bodyMd()),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.errorContainer.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.error.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.radar, size: 14, color: AppColors.onErrorContainer),
                          const SizedBox(width: 4),
                          Text('92% Confidence', style: AppTextStyles.labelMd(color: AppColors.onErrorContainer)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DailyTipCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(color: AppColors.tertiaryContainer, shape: BoxShape.circle),
            child: const Icon(Icons.tips_and_updates_outlined, color: AppColors.onTertiaryContainer, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('daily_tip_title'), style: AppTextStyles.labelLg()),
                const SizedBox(height: 4),
                Text(
                  'Optimal time for applying nitrogen fertilizer to your corn crops is early morning before 9 AM to minimize volatilization losses.',
                  style: AppTextStyles.bodyMd(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
