import 'package:flutter/material.dart';

import '../../config/app_languages.dart';
import '../../l10n/app_locale.dart';
import '../../models/farmer_model.dart';
import '../../services/farmer_service.dart';
import '../../services/notification_settings_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';
import '../auth/login_screen.dart';
import 'about_kisanai_screen.dart';
import 'language_selection_screen.dart';
import 'privacy_terms_screen.dart';

/// Matches Stitch farmer_profile: avatar header with edit action, farmer
/// detail tiles (farm size / primary crop), app settings list, and logout.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final nameController = TextEditingController(text: 'Thomas Miller');
  final phoneController = TextEditingController();
  final locationController = TextEditingController(text: 'Iowa, United States');
  final cropController = TextEditingController(text: 'Soybeans');

  bool _notificationsEnabled = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
    _loadSettings();
  }

  Future<void> loadProfile() async {
    final farmer = await FarmerService.getFarmer();
    if (farmer == null) return;

    nameController.text = farmer.name.isNotEmpty ? farmer.name : nameController.text;
    phoneController.text = farmer.phone;
    locationController.text = farmer.location.isNotEmpty ? farmer.location : locationController.text;
    cropController.text = farmer.crop.isNotEmpty ? farmer.crop : cropController.text;

    setState(() {});
  }

  Future<void> _loadSettings() async {
    final notificationsEnabled = await NotificationSettingsService.getEnabled();
    if (!mounted) return;
    setState(() => _notificationsEnabled = notificationsEnabled);
  }

  Future<void> _openLanguagePicker() async {
    final currentCode = AppLocaleScope.of(context).code;
    final selected = await Navigator.of(context).push<AppLanguage>(
      MaterialPageRoute(builder: (_) => LanguageSelectionScreen(currentCode: currentCode)),
    );
    if (selected == null || !mounted) return;
    await AppLocaleScope.of(context).setLanguage(selected.code);
  }

  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    await NotificationSettingsService.setEnabled(value);
  }

  Future<void> saveProfile() async {
    final farmer = FarmerModel(
      name: nameController.text,
      phone: phoneController.text,
      location: locationController.text,
      crop: cropController.text,
    );
    await FarmerService.save(farmer);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.tr('profile_updated_snackbar'))));
  }

  Future<void> _showEditSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (sheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(context.tr('edit_profile_title'), style: AppTextStyles.titleLg()),
              const SizedBox(height: 16),
              TextField(controller: nameController, decoration: InputDecoration(labelText: context.tr('edit_profile_name'))),
              const SizedBox(height: 12),
              TextField(controller: phoneController, decoration: InputDecoration(labelText: context.tr('edit_profile_phone'))),
              const SizedBox(height: 12),
              TextField(controller: locationController, decoration: InputDecoration(labelText: context.tr('edit_profile_location'))),
              const SizedBox(height: 12),
              TextField(controller: cropController, decoration: InputDecoration(labelText: context.tr('edit_profile_crop'))),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onPressed: () {
                  saveProfile();
                  Navigator.pop(sheetContext);
                },
                child: Text(context.tr('common_save')),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(showAvatar: false),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              children: [
                Stack(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: AppColors.primaryContainer,
                      child: const Icon(Icons.person, size: 44, color: AppColors.onPrimary),
                    ),
                    Positioned(
                      bottom: 0,
                      right: 0,
                      child: GestureDetector(
                        onTap: _showEditSheet,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: AppColors.secondary,
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.surface, width: 2),
                          ),
                          child: const Icon(Icons.edit_outlined, size: 16, color: AppColors.onSecondary),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                AnimatedBuilder(
                  animation: nameController,
                  builder: (context, _) => Text(nameController.text, style: AppTextStyles.headlineLg().copyWith(fontSize: 22)),
                ),
                const SizedBox(height: 4),
                AnimatedBuilder(
                  animation: locationController,
                  builder: (context, _) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 16, color: AppColors.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(locationController.text, style: AppTextStyles.bodyMd()),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.agriculture, size: 18, color: AppColors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(context.tr('profile_farmer_details'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _DetailCard(
                        icon: Icons.straighten,
                        title: context.tr('profile_farm_size'),
                        subtitle: context.tr('profile_total_arable_land'),
                        value: '450',
                        unit: context.tr('profile_acres'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: cropController,
                        builder: (context, _) => _DetailCard(
                          icon: Icons.grass,
                          title: context.tr('profile_primary_crop'),
                          subtitle: context.tr('profile_current_season'),
                          value: cropController.text,
                          unit: '',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.settings_outlined, size: 18, color: AppColors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(context.tr('profile_app_settings'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: [
                        _SettingsTile(
                          icon: Icons.language,
                          title: context.tr('profile_language'),
                          trailing: AppLanguages.byCode(AppLocaleScope.of(context).code).nativeName,
                          onTap: _openLanguagePicker,
                        ),
                        const Divider(height: 1),
                        _SwitchSettingsTile(
                          icon: Icons.notifications_active_outlined,
                          title: context.tr('profile_notifications'),
                          value: _notificationsEnabled,
                          onChanged: _toggleNotifications,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.help_outline, size: 18, color: AppColors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Text(context.tr('profile_support'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLowest,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Material(
                    type: MaterialType.transparency,
                    child: Column(
                      children: [
                        _SettingsTile(
                          icon: Icons.info_outline,
                          title: context.tr('profile_about'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const AboutKisanaiScreen()),
                          ),
                        ),
                        const Divider(height: 1),
                        _SettingsTile(
                          icon: Icons.shield_outlined,
                          title: context.tr('profile_privacy_terms'),
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const PrivacyTermsScreen()),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushAndRemoveUntil(
                        MaterialPageRoute(builder: (_) => const LoginScreen()),
                        (route) => false,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: AppColors.error.withValues(alpha: 0.4)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.logout, color: AppColors.error),
                    label: Text(context.tr('profile_logout'), style: AppTextStyles.labelLg(color: AppColors.error)),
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

class _DetailCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String value;
  final String unit;
  const _DetailCard({required this.icon, required this.title, required this.subtitle, required this.value, required this.unit});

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
          const SizedBox(height: 8),
          Text(title, style: AppTextStyles.labelMd()),
          Text(subtitle, style: AppTextStyles.labelMd().copyWith(fontSize: 10)),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Flexible(child: Text(value, style: AppTextStyles.titleLg(), overflow: TextOverflow.ellipsis)),
              if (unit.isNotEmpty) ...[
                const SizedBox(width: 4),
                Text(unit, style: AppTextStyles.labelMd()),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _SwitchSettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchSettingsTile({required this.icon, required this.title, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => onChanged(!value),
      leading: Icon(icon, color: AppColors.onSurfaceVariant),
      title: Text(title, style: AppTextStyles.bodyLg()),
      trailing: Switch(
        value: value,
        activeColor: AppColors.primary,
        onChanged: onChanged,
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  final VoidCallback onTap;
  const _SettingsTile({required this.icon, required this.title, this.trailing, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Icon(icon, color: AppColors.onSurfaceVariant),
      title: Text(title, style: AppTextStyles.bodyLg()),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailing != null) Text(trailing!, style: AppTextStyles.labelMd()),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
        ],
      ),
    );
  }
}
