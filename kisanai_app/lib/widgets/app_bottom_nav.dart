import 'package:flutter/material.dart';

import '../l10n/app_locale.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

class _NavItemData {
  final IconData icon;
  final IconData activeIcon;
  final String labelKey;
  const _NavItemData(this.icon, this.activeIcon, this.labelKey);
}

/// Shared bottom navigation bar matching the Stitch design: the active tab
/// gets a pill-shaped highlight, inactive tabs stay plain icon + label.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;

  const AppBottomNav({super.key, required this.currentIndex, required this.onTap});

  static const _items = [
    _NavItemData(Icons.home_outlined, Icons.home, 'nav_home'),
    _NavItemData(Icons.storefront_outlined, Icons.storefront, 'nav_market'),
    _NavItemData(Icons.smart_toy_outlined, Icons.smart_toy, 'nav_ai'),
    _NavItemData(Icons.assessment_outlined, Icons.assessment, 'nav_reports'),
    _NavItemData(Icons.person_outline, Icons.person, 'nav_profile'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 12, offset: const Offset(0, -2)),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(_items.length, (index) {
            final item = _items[index];
            final active = index == currentIndex;
            return GestureDetector(
              onTap: () => onTap(index),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: active ? AppColors.secondaryContainer : Colors.transparent,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      active ? item.activeIcon : item.icon,
                      color: active ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant,
                      size: 24,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      context.tr(item.labelKey),
                      style: AppTextStyles.labelMd(
                        color: active ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant,
                      ).copyWith(fontWeight: active ? FontWeight.w600 : FontWeight.w500),
                    ),
                  ],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
