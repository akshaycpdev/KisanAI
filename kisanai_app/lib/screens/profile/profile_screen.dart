import 'package:flutter/material.dart';

import '../../config/app_languages.dart';
import '../../l10n/app_locale.dart';
import '../../models/profile_model.dart';
import '../../services/auth_service.dart';
import '../../services/location_service.dart';
import '../../services/profile_service.dart';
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
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final locationController = TextEditingController();
  final cropController = TextEditingController(text: 'Soybeans');
  final farmSizeController = TextEditingController();

  bool _notificationsEnabled = true;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
    _loadSettings();
  }

  /// Loads the saved profile and, for anything the farmer hasn't
  /// explicitly edited yet (name/phone), falls back to what they gave at
  /// registration — so the account's real name shows up here instead of a
  /// placeholder. Also kicks off an automatic location fix.
  Future<void> loadProfile() async {
    final profile = await ProfileService.getProfile();
    final account = await AuthService.getCurrentUser();

    nameController.text = profile.name.isNotEmpty
        ? profile.name
        : (account?.name.isNotEmpty ?? false)
            ? account!.name
            : nameController.text;
    phoneController.text = profile.phone.isNotEmpty
        ? profile.phone
        : (account?.phone ?? phoneController.text);
    locationController.text = profile.location.isNotEmpty ? profile.location : locationController.text;
    cropController.text = profile.crop.isNotEmpty ? profile.crop : cropController.text;
    farmSizeController.text = profile.farmSize;

    setState(() {});

    // Always re-check the device location in the background so the
    // profile reflects where the farmer actually is, rather than
    // whatever was saved last time.
    _autoDetectLocation();
  }

  /// Tracks the farmer's current location automatically using the
  /// device's GPS instead of asking them to type it in. Silently no-ops
  /// if permission is denied or the location can't be resolved, leaving
  /// whatever location value was last saved.
  Future<void> _autoDetectLocation() async {
    if (!mounted) return;
    setState(() => _locating = true);

    final placeName = await LocationService.getCurrentPlaceName();

    if (!mounted) return;
    setState(() => _locating = false);

    if (placeName == null || placeName == locationController.text) return;

    setState(() => locationController.text = placeName);
    await saveProfile();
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
    final profile = ProfileModel(
      name: nameController.text,
      phone: phoneController.text,
      location: locationController.text,
      crop: cropController.text,
      farmSize: farmSizeController.text,
    );
    await ProfileService.saveProfile(profile);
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
              StatefulBuilder(
                builder: (sheetContext, setSheetState) {
                  return TextField(
                    controller: locationController,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: context.tr('edit_profile_location'),
                      helperText: _locating ? 'Detecting your location…' : 'Tracked automatically from your device',
                      suffixIcon: IconButton(
                        icon: _locating
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.my_location, size: 20),
                        onPressed: _locating
                            ? null
                            : () async {
                                await _autoDetectLocation();
                                setSheetState(() {});
                              },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: farmSizeController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: context.tr('edit_profile_farm_size')),
              ),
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
                GestureDetector(
                  onTap: _locating ? null : _autoDetectLocation,
                  child: AnimatedBuilder(
                    animation: locationController,
                    builder: (context, _) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 16, color: AppColors.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          locationController.text.isNotEmpty ? locationController.text : 'Detecting location…',
                          style: AppTextStyles.bodyMd(),
                        ),
                        if (_locating) ...[
                          const SizedBox(width: 6),
                          const SizedBox(
                            width: 12,
                            height: 12,
                            child: CircularProgressIndicator(strokeWidth: 1.5),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Align(
                  alignment: Alignment.centerLeft,
                  child: Row(
                    children: [
                      const Icon(Icons.agriculture, size: 18, color: AppColors.onSurfaceVariant),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(context.tr('profile_farmer_details'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                      ),
                      GestureDetector(
                        onTap: _showEditSheet,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          child: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: AnimatedBuilder(
                        animation: farmSizeController,
                        builder: (context, _) => GestureDetector(
                          onTap: _showEditSheet,
                          child: _DetailCard(
                            icon: Icons.straighten,
                            title: context.tr('profile_farm_size'),
                            subtitle: context.tr('profile_total_arable_land'),
                            value: farmSizeController.text.isNotEmpty ? farmSizeController.text : '—',
                            unit: farmSizeController.text.isNotEmpty ? context.tr('profile_acres') : '',
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: cropController,
                        builder: (context, _) => GestureDetector(
                          onTap: _showEditSheet,
                          child: _DetailCard(
                            icon: Icons.grass,
                            title: context.tr('profile_primary_crop'),
                            subtitle: context.tr('profile_current_season'),
                            value: cropController.text.isNotEmpty ? cropController.text : '—',
                            unit: '',
                          ),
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
                    onPressed: () async {
                      // Clear the saved session so the splash screen sends
                      // the farmer back to the login screen next time the
                      // app opens, instead of staying signed in forever.
                      await AuthService.logout();
                      if (!context.mounted) return;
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
