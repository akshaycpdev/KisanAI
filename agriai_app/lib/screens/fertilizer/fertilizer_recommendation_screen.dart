import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Matches Stitch fertilizer_recommendation: NPK breakdown, dosage &
/// frequency tiles, safety directives, and an organic alternative card.
class FertilizerRecommendationScreen extends StatelessWidget {
  const FertilizerRecommendationScreen({super.key});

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
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.maybePop(context)),
                    Text('Recommendation', style: AppTextStyles.titleLg()),
                  ],
                ),
                const SizedBox(height: 8),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [AppColors.primaryContainer, AppColors.secondary]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tomato Blight Remediation',
                          style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.bold)),
                      Text('Field A2', style: AppTextStyles.bodyMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
                      const SizedBox(height: 8),
                      Text('Agri-Nitro Plus™ formulation', style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
                      Text('Optimal recovery treatment for mid-stage blighted tomato crops.',
                          style: AppTextStyles.bodyMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
                    ],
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
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Primary Fertilizer', style: AppTextStyles.labelMd()),
                              Text('Synthetic Fast-Acting Nitrogen', style: AppTextStyles.labelLg()),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: AppColors.secondaryContainer, borderRadius: BorderRadius.circular(20)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.verified, size: 14, color: AppColors.onSecondaryContainer),
                                const SizedBox(width: 4),
                                Text('Highly Recommended', style: AppTextStyles.labelMd(color: AppColors.onSecondaryContainer)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(child: _NpkTile(label: 'Nitrogen (N)', value: '15%')),
                          const SizedBox(width: 8),
                          Expanded(child: _NpkTile(label: 'Phosphorus (P)', value: '5%')),
                          const SizedBox(width: 8),
                          Expanded(child: _NpkTile(label: 'Potassium (K)', value: '10%')),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _DetailTile(
                        icon: Icons.water_drop_outlined,
                        title: 'Dosage',
                        big: '2.5',
                        unit: 'Liters / Hectare',
                        note: 'Dilute 1 part solution with 10 parts water before foliar application to avoid leaf burn.',
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _DetailTile(
                        icon: Icons.calendar_month_outlined,
                        title: 'Frequency',
                        big: 'Every 14',
                        unit: 'Days',
                        note: 'Apply early morning or late afternoon. Discontinue 3 weeks prior to harvest.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.onPrimary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          icon: const Icon(Icons.inventory_2_outlined, size: 18),
                          label: Text('Log Application', style: AppTextStyles.labelMd(color: AppColors.onPrimary)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          onPressed: () {},
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: AppColors.outlineVariant),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          icon: const Icon(Icons.share_outlined, size: 18),
                          label: Text('Share', style: AppTextStyles.labelMd()),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.errorContainer.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.warning_rounded, color: AppColors.error, size: 18),
                          const SizedBox(width: 6),
                          Text('Safety Directives', style: AppTextStyles.labelLg()),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _SafetyLine(Icons.masks_outlined, 'Requires N95 respirator during mixing phase.'),
                      _SafetyLine(Icons.front_hand_outlined, 'Use nitrile gloves to prevent dermal absorption.'),
                      _SafetyLine(Icons.grain, 'Do not apply if heavy rain is expected within 24h.'),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(color: AppColors.tertiaryContainer, shape: BoxShape.circle),
                        child: const Icon(Icons.eco, color: AppColors.onTertiaryContainer),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Organic Alternative', style: AppTextStyles.labelLg()),
                            Text('Liquid Kelp Extract + Fish Emulsion blend. Efficacy: Moderate', style: AppTextStyles.bodyMd()),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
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

class _NpkTile extends StatelessWidget {
  final String label;
  final String value;
  const _NpkTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Text(value, style: AppTextStyles.titleLg(color: AppColors.primary)),
          Text(label, style: AppTextStyles.labelMd(), textAlign: TextAlign.center),
        ],
      ),
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String big;
  final String unit;
  final String note;
  const _DetailTile({required this.icon, required this.title, required this.big, required this.unit, required this.note});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary),
          const SizedBox(height: 6),
          Text(title, style: AppTextStyles.labelMd()),
          Text(big, style: AppTextStyles.titleLg()),
          Text(unit, style: AppTextStyles.labelMd()),
          const SizedBox(height: 6),
          Text(note, style: AppTextStyles.labelMd().copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

class _SafetyLine extends StatelessWidget {
  final IconData icon;
  final String text;
  const _SafetyLine(this.icon, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: AppTextStyles.bodyMd(color: AppColors.onErrorContainer))),
        ],
      ),
    );
  }
}
