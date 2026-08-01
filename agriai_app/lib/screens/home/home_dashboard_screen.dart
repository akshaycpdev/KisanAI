import 'package:flutter/material.dart';

import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';
//import '../scan/plant_scan_screen.dart';
import '../chat/chat_screen.dart';
import '../market/market_prices_screen.dart';
//import '../schemes/agricultural_schemes_screen.dart';
import '../fertilizer/fertilizer_recommendation_screen.dart';
//import '../satellite/satellite_monitoring_screen.dart';
import '../history/history_screen.dart';

/// Matches Stitch home_dashboard: weather widget, critical disease alert,
/// quick action grid, and recent activity feed.
class HomeDashboardScreen extends StatelessWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Good Morning, Farmer', style: AppTextStyles.titleLg()),
            const SizedBox(height: 12),
            _WeatherCard(),
            const SizedBox(height: 20),
            _AlertCard(),
            const SizedBox(height: 24),
            Text('Quick Actions', style: AppTextStyles.titleLg()),
            const SizedBox(height: 12),
            _QuickActionsGrid(),
            const SizedBox(height: 24),
            Text('Recent Activity', style: AppTextStyles.titleLg()),
            const SizedBox(height: 12),
            _RecentScanCard(),
            const SizedBox(height: 12),
            _DailyTipCard(),
          ],
        ),
      ),
    );
  }
}

class _WeatherCard extends StatelessWidget {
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: const BoxDecoration(color: AppColors.secondaryContainer, shape: BoxShape.circle),
                child: const Icon(Icons.light_mode, color: AppColors.onSecondaryContainer, size: 30),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('24°C', style: AppTextStyles.headlineLg().copyWith(fontSize: 24)),
                  Text('Sunny', style: AppTextStyles.labelMd()),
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
                    Text('Humidity', style: AppTextStyles.labelMd()),
                  ],
                ),
                Text('65%', style: AppTextStyles.titleLg()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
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
                Text('High Risk: Leaf Blight',
                    style: AppTextStyles.labelLg(color: AppColors.onErrorContainer).copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(
                  'Weather conditions are highly favorable for blight spread in your region over the next 48 hours.',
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
  final String label;
  final Color iconColor;
  final bool filled;
  final VoidCallback onTap;
  _ActionItem(this.icon, this.label, this.iconColor, this.onTap, {this.filled = false});
}

class _QuickActionsGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      _ActionItem(
  Icons.document_scanner_outlined,
  'Scan Plant',
  AppColors.onPrimary,
  () {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Plant Scan Screen Coming Soon"),
      ),
    );
  },
  filled: true,
),
      _ActionItem(Icons.smart_toy_outlined, 'AI Assistant', AppColors.primary,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatScreen()))),
      _ActionItem(Icons.storefront_outlined, 'Market Prices', AppColors.tertiary,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MarketPricesScreen()))),
      _ActionItem(
  Icons.account_balance_outlined,
  'Govt Schemes',
  AppColors.secondary,
  () {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Government Schemes Coming Soon"),
      ),
    );
  },
),
      _ActionItem(Icons.water_drop_outlined, 'Fertilizer', AppColors.onSurfaceVariant,
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Fertilizer Recommendations Coming Soon"),
              ),
            );
          }),
      _ActionItem(Icons.psychology_outlined, 'Recommendations', AppColors.primary,
          () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ChatScreen()))),
      _ActionItem(
  Icons.satellite_alt_outlined,
  'Satellite',
  AppColors.tertiary,
  () {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Satellite Monitoring Coming Soon"),
      ),
    );
  },
),
      _ActionItem(Icons.assessment_outlined, 'Reports', AppColors.onSurfaceVariant,
          () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Reports Coming Soon"),
              ),
            );
          }),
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
                    item.label,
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
                Text('Daily Farming Tip', style: AppTextStyles.labelLg()),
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
