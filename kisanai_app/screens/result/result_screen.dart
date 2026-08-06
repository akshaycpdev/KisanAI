import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/advisory_model.dart';
import '../../models/severity_model.dart';
import '../../models/weather_model.dart';
import '../../models/crop_recommendation_model.dart';
import '../../models/disease_risk_model.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';
import '../chat/chat_screen.dart';
import '../fertilizer/fertilizer_recommendation_screen.dart';
import '../../services/pdf_service.dart';
import '../maps/nearby_shops_map_screen.dart';

/// Matches Stitch disease_result_analysis: hero leaf photo with a floating
/// confidence card, severity/spread stat tiles, treatment, symptoms,
/// prevention, fertilizer suggestion, and action buttons.
class ResultScreen extends StatelessWidget {
  final File image;
  final Map<String, dynamic> result;
  final WeatherModel? weather;
  final AdvisoryModel? advisory;
  final SeverityModel? severity;
  final DiseaseRiskModel? diseaseRisk;
  final List<CropRecommendationModel> recommendedCrops;

  const ResultScreen({
    super.key,
    required this.image,
    required this.result,
    this.weather,
    this.advisory,
    this.severity,
    this.diseaseRisk,
    required this.recommendedCrops,
  });

  String get _crop => result['crop']?.toString() ?? 'Rice';
  String get _disease => result['disease']?.toString() ?? severity?.severity ?? 'Blast';
  double get _confidence => severity != null ? severity!.confidence : (result['confidence'] as num?)?.toDouble() ?? 92;
  String get _severityLabel => severity?.severity ?? 'Moderate';
  String get _spreadRisk => diseaseRisk?.level ?? 'High';
  String get _treatment => advisory?.diseaseControl ??
      advisory?.recommendation ??
      'Apply Tricyclazole or Isoprothiolane based fungicides immediately. Ensure even coverage across the canopy. Avoid high nitrogen application during this stage.';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Column(
              children: [
                _HeroWithConfidenceCard(
                  image: image,
                  crop: _crop,
                  disease: _disease,
                  confidence: _confidence,
                ),
                const SizedBox(height: 56),

                Row(
                  children: [
                    Expanded(
                      child: _StatTile(
                        icon: Icons.thermostat,
                        iconColor: AppColors.secondary,
                        label: 'Severity',
                        value: _severityLabel,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatTile(
                        icon: Icons.trending_up,
                        iconColor: AppColors.error,
                        label: 'Spread Risk',
                        value: _spreadRisk,
                        valueColor: AppColors.error,
                        tint: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                _SectionCard(
                  icon: Icons.healing_outlined,
                  iconColor: AppColors.primary,
                  title: 'Immediate Treatment',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_treatment, style: AppTextStyles.bodyMd()),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: ['Tricyclazole', 'Isoprothiolane']
                            .map((chip) => Chip(
                                  label: Text(chip, style: AppTextStyles.labelMd()),
                                  backgroundColor: AppColors.surface,
                                  side: BorderSide(color: AppColors.outlineVariant),
                                ))
                            .toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                _SectionCard(
                  icon: Icons.search,
                  iconColor: AppColors.onSurfaceVariant,
                  title: 'Observed Symptoms',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: const [
                      _BulletLine('Spindle-shaped lesions with gray centers.'),
                      _BulletLine('Brown to reddish-brown margins on leaves.'),
                      _BulletLine('Stunted growth in severely affected areas.'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                _SectionCard(
                  icon: Icons.shield_outlined,
                  iconColor: AppColors.onSurfaceVariant,
                  title: 'Future Prevention',
                  child: Text(
                    advisory?.recommendation.isNotEmpty == true
                        ? advisory!.recommendation
                        : 'Use resistant varieties for next planting. Manage water effectively to avoid prolonged dew periods. Balance fertilizer usage, avoiding excessive nitrogen.',
                    style: AppTextStyles.bodyMd(),
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => FertilizerRecommendationScreen(
                          crop: _crop,
                          disease: _disease,
                          soil: 'Loamy',
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceVariant,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.eco, color: AppColors.onSurfaceVariant),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('RECOMMENDED FERTILIZER',
                                  style: AppTextStyles.labelMd().copyWith(letterSpacing: 1)),
                              Text(advisory?.fertilizer ?? 'Tap to get a live recommendation', style: AppTextStyles.labelLg()),
                              Row(
                                children: [
                                  const Icon(Icons.storefront_outlined, size: 14, color: AppColors.primary),
                                  const SizedBox(width: 4),
                                  Text('View dosage & schedule', style: AppTextStyles.labelMd(color: AppColors.primary)),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryContainer,
                      foregroundColor: AppColors.onPrimaryContainer,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text('Scan Another Leaf', style: AppTextStyles.labelLg(color: AppColors.onPrimaryContainer).copyWith(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const NearbyShopsMapScreen(),
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.surfaceVariant,
                            foregroundColor: AppColors.onSurfaceVariant,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.map_outlined),
                          label: Text('Nearby Shops', style: AppTextStyles.labelMd()),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatScreen())),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.surfaceVariant,
                            foregroundColor: AppColors.onSurfaceVariant,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.smart_toy_outlined),
                          label: Text('AI Assistant', style: AppTextStyles.labelMd()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () => PdfService.generateReport(
                      crop: _crop,
                      disease: _disease,
                      confidence: _confidence,
                      inference: (result['inference_ms'] as num?)?.toDouble() ?? 0,
                      description: result['description']?.toString() ?? '',
                      symptoms: (result['symptoms'] as List?) ?? const [],
                      treatment: (result['treatment'] as List?) ?? const [],
                      prevention: (result['prevention'] as List?) ?? const [],
                      image: image,
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.outline),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.picture_as_pdf_outlined, color: AppColors.primary),
                    label: Text('Generate PDF Report', style: AppTextStyles.labelLg(color: AppColors.primary)),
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

class _HeroWithConfidenceCard extends StatelessWidget {
  final File image;
  final String crop;
  final String disease;
  final double confidence;

  const _HeroWithConfidenceCard({
    required this.image,
    required this.crop,
    required this.disease,
    required this.confidence,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 256 + 56,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: SizedBox(
              height: 256,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(image, fit: BoxFit.cover),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withValues(alpha: 0.4), Colors.transparent],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: -56,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerLowest,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 16, offset: const Offset(0, 4))],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CROP: ${crop.toUpperCase()}', style: AppTextStyles.labelMd().copyWith(letterSpacing: 1)),
                            const SizedBox(height: 4),
                            Text('Disease: $disease', style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w600)),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(color: AppColors.errorContainer, shape: BoxShape.circle),
                          child: const Icon(Icons.warning_rounded, color: AppColors.onErrorContainer, size: 20),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Confidence Level', style: AppTextStyles.labelMd()),
                        Text('${confidence.round()}%', style: AppTextStyles.labelMd(color: AppColors.primary).copyWith(fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: (confidence / 100).clamp(0, 1),
                        minHeight: 8,
                        backgroundColor: AppColors.surfaceVariant,
                        valueColor: const AlwaysStoppedAnimation(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color? valueColor;
  final bool tint;

  const _StatTile({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    this.valueColor,
    this.tint = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint ? AppColors.error.withValues(alpha: 0.08) : AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint ? AppColors.error.withValues(alpha: 0.2) : AppColors.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Icon(icon, color: iconColor, size: 28),
          const SizedBox(height: 4),
          Text(label, style: AppTextStyles.labelMd()),
          const SizedBox(height: 4),
          Text(value, style: AppTextStyles.titleLg(color: valueColor ?? AppColors.onSurface)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final Widget child;

  const _SectionCard({required this.icon, required this.iconColor, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 20),
              const SizedBox(width: 8),
              Text(title, style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _BulletLine extends StatelessWidget {
  final String text;
  const _BulletLine(this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 6, right: 8),
            child: Icon(Icons.circle, size: 6, color: AppColors.primary),
          ),
          Expanded(child: Text(text, style: AppTextStyles.bodyMd())),
        ],
      ),
    );
  }
}
