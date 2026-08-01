import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Matches Stitch satellite_crop_monitoring: field selector, NDVI/RGB toggle,
/// health-zone legend, vegetation health gauge, and telemetry stat grid.
class SatelliteMonitoringScreen extends StatefulWidget {
  const SatelliteMonitoringScreen({super.key});

  @override
  State<SatelliteMonitoringScreen> createState() => _SatelliteMonitoringScreenState();
}

class _SatelliteMonitoringScreenState extends State<SatelliteMonitoringScreen> {
  final _fields = const ['North Sector - Corn', 'East Sector - Soybeans', 'South Valley - Wheat'];
  String _selectedField = 'North Sector - Corn';
  bool _ndviView = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Satellite Monitoring', style: AppTextStyles.titleLg()),
                Text('Real-time telemetry & field health', style: AppTextStyles.bodyMd()),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: _selectedField,
                      isExpanded: true,
                      icon: const Icon(Icons.expand_more),
                      items: _fields.map((f) => DropdownMenuItem(value: f, child: Text(f, style: AppTextStyles.bodyLg()))).toList(),
                      onChanged: (v) => setState(() => _selectedField = v!),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.satellite_alt_outlined, color: AppColors.primary, size: 18),
                              const SizedBox(width: 6),
                              Text('Multispectral Field Analysis', style: AppTextStyles.labelLg()),
                            ],
                          ),
                          Container(
                            decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(20)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _ToggleButton('NDVI', _ndviView, () => setState(() => _ndviView = true)),
                                _ToggleButton('RGB', !_ndviView, () => setState(() => _ndviView = false)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          height: 180,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _ndviView
                                  ? [AppColors.secondary, AppColors.warning, AppColors.error]
                                  : [AppColors.tertiary, AppColors.secondaryContainer, AppColors.primaryContainer],
                            ),
                          ),
                          child: const Center(child: Icon(Icons.grain, size: 40, color: Colors.white70)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _LegendDot(AppColors.secondary, 'Optimal'),
                          _LegendDot(AppColors.warning, 'Stressed'),
                          _LegendDot(AppColors.error, 'Critical'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    children: [
                      Text('Overall Vegetation Health', style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
                      const SizedBox(height: 8),
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 96,
                            height: 96,
                            child: CircularProgressIndicator(
                              value: 0.82,
                              strokeWidth: 8,
                              backgroundColor: Colors.white.withValues(alpha: 0.25),
                              valueColor: const AlwaysStoppedAnimation(Colors.white),
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('82', style: AppTextStyles.headlineLg(color: AppColors.onPrimary)),
                              Text('Good', style: AppTextStyles.labelMd(color: AppColors.onPrimary)),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text('Trend: +4.2%  •  Updated: 2h ago', style: AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.6,
                  children: const [
                    _TelemetryTile(Icons.psychology_outlined, '0.78', 'Avg NDVI'),
                    _TelemetryTile(Icons.thermostat, '24°C', 'Surface Temp'),
                    _TelemetryTile(Icons.water_drop_outlined, '12mm', 'Est. Rainfall'),
                    _TelemetryTile(Icons.air, '65%', 'Soil Moisture'),
                  ],
                ),
                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.analytics_outlined),
                    label: Text('Generate Detailed Report', style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleButton(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label, style: AppTextStyles.labelMd(color: active ? AppColors.onPrimary : AppColors.onSurfaceVariant)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.labelMd()),
      ],
    );
  }
}

class _TelemetryTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _TelemetryTile(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.tertiary, size: 20),
          const Spacer(),
          Text(value, style: AppTextStyles.titleLg()),
          Text(label, style: AppTextStyles.labelMd()),
        ],
      ),
    );
  }
}
