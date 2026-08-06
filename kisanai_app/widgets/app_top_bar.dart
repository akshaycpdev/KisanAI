import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Shared top app bar used across every screen: avatar + "KISANAI" wordmark
/// on the left, a notification bell (with optional unread dot) on the right.
class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback? onAvatarTap;
  final VoidCallback? onNotificationTap;
  final bool hasUnread;
  final bool showAvatar;

  const AppTopBar({
    super.key,
    this.onAvatarTap,
    this.onNotificationTap,
    this.hasUnread = true,
    this.showAvatar = true,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    return Container(
      height: preferredSize.height,
      color: AppColors.surface,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          if (showAvatar) ...[
            GestureDetector(
              onTap: onAvatarTap,
              child: CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.surfaceVariant,
                child: Icon(Icons.person, color: AppColors.onSurfaceVariant),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Text('KISANAI', style: AppTextStyles.headlineLg(color: AppColors.primary).copyWith(fontWeight: FontWeight.bold)),
          const Spacer(),
          Stack(
            clipBehavior: Clip.none,
            children: [
              IconButton(
                onPressed: onNotificationTap,
                icon: Icon(Icons.notifications_outlined, color: AppColors.onSurfaceVariant),
              ),
              if (hasUnread)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 2),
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
