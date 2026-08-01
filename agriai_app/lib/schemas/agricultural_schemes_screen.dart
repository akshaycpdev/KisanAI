import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

class _Scheme {
  final IconData icon;
  final String title;
  final String category;
  final List<String> benefits;
  final List<String> eligibility;
  final bool saved;
  const _Scheme(this.icon, this.title, this.category, this.benefits, this.eligibility, {this.saved = false});
}

/// Matches Stitch agricultural_schemes: category filter chips + scheme cards
/// with benefits, eligibility, and Apply Now / Visit Site actions.
class AgriculturalSchemesScreen extends StatefulWidget {
  const AgriculturalSchemesScreen({super.key});

  @override
  State<AgriculturalSchemesScreen> createState() => _AgriculturalSchemesScreenState();
}

class _AgriculturalSchemesScreenState extends State<AgriculturalSchemesScreen> {
  final _categories = const ['All Schemes', 'Subsidies', 'Insurance', 'Equipment', 'Loans'];
  String _selected = 'All Schemes';

  final _schemes = const [
    _Scheme(
      Icons.account_balance_outlined,
      'PM-Kisan Samman Nidhi',
      'Income Support',
      ['₹6,000 per year in three equal installments.', 'Direct Benefit Transfer (DBT) to bank accounts.'],
      ['Small and marginal farmers.', 'Must have cultivable land holding.'],
      saved: true,
    ),
    _Scheme(
      Icons.spa_outlined,
      'Pradhan Mantri Fasal Bima Yojana',
      'Crop Insurance',
      ['Comprehensive insurance cover against failure of crops.', 'Low premium rates (1.5% to 2%).'],
      ['All farmers growing notified crops in notified areas.'],
    ),
    _Scheme(
      Icons.water_drop_outlined,
      'Pradhan Mantri Krishi Sinchayee Yojana',
      'Irrigation Support',
      ['Subsidies for micro-irrigation systems (drip/sprinkler).', 'Water conservation assistance.'],
      ['Farmers with arable land.', 'Co-operative societies and self-help groups.'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Government Schemes', style: AppTextStyles.titleLg()),
                const SizedBox(height: 4),
                Text('Discover and apply for agricultural subsidies and support programs.', style: AppTextStyles.bodyMd()),
                const SizedBox(height: 12),
                TextField(
                  decoration: InputDecoration(
                    hintText: 'Search schemes',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _categories.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final cat = _categories[i];
                final active = cat == _selected;
                return ChoiceChip(
                  label: Text(cat, style: AppTextStyles.labelMd(color: active ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant)),
                  selected: active,
                  selectedColor: AppColors.secondaryContainer,
                  backgroundColor: AppColors.surfaceContainerLow,
                  shape: StadiumBorder(side: BorderSide(color: active ? Colors.transparent : AppColors.outlineVariant)),
                  onSelected: (_) => setState(() => _selected = cat),
                );
              },
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: _schemes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) => _SchemeCard(scheme: _schemes[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _SchemeCard extends StatelessWidget {
  final _Scheme scheme;
  const _SchemeCard({required this.scheme});

  @override
  Widget build(BuildContext context) {
    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: AppColors.primaryContainer, borderRadius: BorderRadius.circular(12)),
                child: Icon(scheme.icon, color: AppColors.onPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(scheme.title, style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.tertiaryContainer, borderRadius: BorderRadius.circular(20)),
                      child: Text(scheme.category, style: AppTextStyles.labelMd(color: AppColors.onTertiaryContainer)),
                    ),
                  ],
                ),
              ),
              Icon(scheme.saved ? Icons.bookmark : Icons.bookmark_add_outlined,
                  color: scheme.saved ? AppColors.primary : AppColors.onSurfaceVariant),
            ],
          ),
          const SizedBox(height: 12),
          _Block(icon: Icons.check_circle, label: 'Benefits', lines: scheme.benefits, color: AppColors.secondary),
          const SizedBox(height: 8),
          _Block(icon: Icons.verified_user_outlined, label: 'Eligibility', lines: scheme.eligibility, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: ElevatedButton(
                    onPressed: () {},
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text('Apply Now', style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.outlineVariant),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    icon: const Icon(Icons.open_in_new, size: 16),
                    label: Text('Visit Site', style: AppTextStyles.labelMd()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<String> lines;
  final Color color;
  const _Block({required this.icon, required this.label, required this.lines, required this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label, style: AppTextStyles.labelMd().copyWith(fontWeight: FontWeight.w600)),
          ],
        ),
        const SizedBox(height: 4),
        ...lines.map((l) => Padding(
              padding: const EdgeInsets.only(left: 22, bottom: 2),
              child: Text('• $l', style: AppTextStyles.bodyMd()),
            )),
      ],
    );
  }
}
