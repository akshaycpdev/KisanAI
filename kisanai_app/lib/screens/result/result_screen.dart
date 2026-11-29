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
import '../shops/nearby_shops_map_screen.dart';
import '../../services/pdf_service.dart';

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

  String get _crop => result['crop']?.toString() ?? 'Unknown';
  String get _disease => result['disease']?.toString() ?? (severity?.severity ?? 'Unknown');
  double get _confidence => (result['confidence'] as num?)?.toDouble() ?? (severity?.confidence ?? 0);

  bool get _isUnclear =>
      (result['low_confidence'] == true) ||
      _crop.toLowerCase().contains('unknown') ||
      _crop.toLowerCase().contains('unclear') ||
      _disease.toLowerCase().contains('unclear') ||
      _confidence < 50.0;

  bool get _isHealthy => _disease.toLowerCase() == 'healthy';

  String get _severityLabel => _isHealthy
      ? 'Healthy (0%)'
      : _isUnclear
          ? 'N/A'
          : (severity?.severity ?? 'Moderate');

  String get _spreadRisk => _isHealthy
      ? 'None'
      : _isUnclear
          ? 'Low'
          : (diseaseRisk?.level ?? 'High');

  String get _treatment {
    final List treatmentList = (result['treatment'] as List?) ?? [];
    if (treatmentList.isNotEmpty) {
      return treatmentList.join('\n• ');
    }
    if (_isHealthy) {
      return 'No treatment required. Your crop is in good health! Continue regular irrigation and balanced NPK nutrition.';
    }
    if (_isUnclear) {
      return 'No treatment suggested. The model cannot reliably identify a plant disease on this image. Please retake a clear photo of an affected crop leaf.';
    }
    return advisory?.diseaseControl ??
        advisory?.recommendation ??
        'Monitor crop closely and consult an agricultural extension specialist.';
  }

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
                  isUnclear: _isUnclear,
                  isHealthy: _isHealthy,
                ),
                const SizedBox(height: 56),

                if (_isUnclear) ...[
                  _SectionCard(
                    icon: Icons.help_outline,
                    iconColor: AppColors.warning,
                    title: 'Image Unclear or Not a Crop Leaf',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result['warning']?.toString() ??
                              'The model could not identify a clear crop disease with sufficient confidence.',
                          style: AppTextStyles.bodyMd(),
                        ),
                        const SizedBox(height: 12),
                        const _BulletLine('Photo may be blurry, out of focus, or in low lighting.'),
                        const _BulletLine('Subject may not be one of the 14 supported crops.'),
                        const _BulletLine('Non-leaf surface or background was detected.'),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceContainerHigh,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.lightbulb_outline, color: AppColors.primary, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Guidance: Hold camera 15-20cm from an affected crop leaf in natural daylight and tap to focus.',
                                  style: AppTextStyles.labelMd(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ] else if (_isHealthy) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          icon: Icons.check_circle_outline,
                          iconColor: AppColors.primary,
                          label: 'Foliage Health',
                          value: '100% Healthy',
                          valueColor: AppColors.primary,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _StatTile(
                          icon: Icons.shield_outlined,
                          iconColor: AppColors.primary,
                          label: 'Pathogen Risk',
                          value: 'Zero Detected',
                          valueColor: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _SectionCard(
                    icon: Icons.eco_outlined,
                    iconColor: AppColors.primary,
                    title: 'Crop Health Summary',
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result['description']?.toString() ??
                              'This leaf exhibits healthy tissue with normal coloration and zero pathogen symptoms.',
                          style: AppTextStyles.bodyMd(),
                        ),
                        const SizedBox(height: 10),
                        const _BulletLine('Maintain standard irrigation and balanced fertilizer schedule.'),
                        const _BulletLine('Inspect weekly to ensure continuous foliage protection.'),
                      ],
                    ),
                  ),
                ] else ...[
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
                    child: Text(_treatment, style: AppTextStyles.bodyMd()),
                  ),
                  const SizedBox(height: 12),
                  if (((result['symptoms'] as List?) ?? []).isNotEmpty) ...[
                    _SectionCard(
                      icon: Icons.search,
                      iconColor: AppColors.onSurfaceVariant,
                      title: 'Observed Symptoms',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: ((result['symptoms'] as List?) ?? [])
                            .map((s) => _BulletLine(s.toString()))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (((result['prevention'] as List?) ?? []).isNotEmpty) ...[
                    _SectionCard(
                      icon: Icons.shield_outlined,
                      iconColor: AppColors.onSurfaceVariant,
                      title: 'Future Prevention',
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: ((result['prevention'] as List?) ?? [])
                            .map((p) => _BulletLine(p.toString()))
                            .toList(),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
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
                            MaterialPageRoute(builder: (_) => const NearbyShopsMapScreen()),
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
  final bool isUnclear;
  final bool isHealthy;

  const _HeroWithConfidenceCard({
    required this.image,
    required this.crop,
    required this.disease,
    required this.confidence,
    this.isUnclear = false,
    this.isHealthy = false,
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isUnclear ? 'UNCLEAR IMAGE' : 'CROP: ${crop.toUpperCase()}',
                                style: AppTextStyles.labelMd().copyWith(letterSpacing: 1),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                isUnclear ? 'No Disease Detected' : 'Disease: $disease',
                                style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w600),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: isHealthy
                                ? AppColors.primaryContainer
                                : (isUnclear ? AppColors.surfaceVariant : AppColors.errorContainer),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isHealthy
                                ? Icons.check_circle
                                : (isUnclear ? Icons.help_outline : Icons.warning_rounded),
                            color: isHealthy
                                ? AppColors.onPrimaryContainer
                                : (isUnclear ? AppColors.onSurfaceVariant : AppColors.onErrorContainer),
                            size: 20,
                          ),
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
