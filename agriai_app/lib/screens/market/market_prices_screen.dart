import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

class _MarketItem {
  final String crop;
  final String market;
  final double price;
  final double changePercent;
  final IconData icon;
  const _MarketItem(this.crop, this.market, this.price, this.changePercent, this.icon);
}

/// Matches Stitch live_market_prices: search + filter bar, price cards with
/// trend arrows, and a mini price-history chart for the selected crop.
class MarketPricesScreen extends StatefulWidget {
  const MarketPricesScreen({super.key});

  @override
  State<MarketPricesScreen> createState() => _MarketPricesScreenState();
}

class _MarketPricesScreenState extends State<MarketPricesScreen> {
  final _items = const [
    _MarketItem('Rice (Paddy)', 'Karnataka Mandi', 2150, 3.2, Icons.grass),
    _MarketItem('Wheat', 'National Avg.', 2450, -1.4, Icons.grain),
    _MarketItem('Tomato', 'Local Market', 1800, 5.6, Icons.local_florist),
    _MarketItem('Onion', 'Regional Hub', 1650, -0.8, Icons.circle),
    _MarketItem('Cotton', 'National Avg.', 6200, 2.1, Icons.grass),
    _MarketItem('Maize', 'Karnataka Mandi', 1980, 0.6, Icons.grain),
  ];

  String query = '';

  @override
  Widget build(BuildContext context) {
    final filtered = _items.where((e) => e.crop.toLowerCase().contains(query.toLowerCase())).toList();

    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: InputDecoration(
                      hintText: 'Search crop, e.g. Rice',
                      prefixIcon: const Icon(Icons.search),
                      filled: true,
                      fillColor: AppColors.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(color: AppColors.surfaceContainerLow, borderRadius: BorderRadius.circular(14)),
                  child: IconButton(icon: const Icon(Icons.tune), onPressed: () {}),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: filtered.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = filtered[index];
                final up = item.changePercent >= 0;
                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(color: AppColors.secondaryContainer, borderRadius: BorderRadius.circular(14)),
                        child: Icon(item.icon, color: AppColors.onSecondaryContainer),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.crop, style: AppTextStyles.labelLg()),
                            Text(item.market, style: AppTextStyles.labelMd()),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('₹${item.price.toStringAsFixed(0)}', style: AppTextStyles.titleLg()),
                          Row(
                            children: [
                              Icon(up ? Icons.trending_up : Icons.trending_down,
                                  size: 14, color: up ? AppColors.secondary : AppColors.error),
                              const SizedBox(width: 2),
                              Text('${item.changePercent.abs().toStringAsFixed(1)}%',
                                  style: AppTextStyles.labelMd(color: up ? AppColors.secondary : AppColors.error)),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
