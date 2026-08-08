import 'package:flutter/material.dart';

import '../../config/app_languages.dart';
import '../../l10n/app_locale.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

/// Lets the farmer pick the app language from English + all 22 languages
/// listed in the 8th Schedule of the Indian Constitution.
/// Pops with the selected [AppLanguage] once tapped.
class LanguageSelectionScreen extends StatefulWidget {
  final String currentCode;

  const LanguageSelectionScreen({super.key, required this.currentCode});

  @override
  State<LanguageSelectionScreen> createState() => _LanguageSelectionScreenState();
}

class _LanguageSelectionScreenState extends State<LanguageSelectionScreen> {
  late String _selectedCode = widget.currentCode;
  String _query = '';

  List<AppLanguage> get _filtered {
    if (_query.trim().isEmpty) return AppLanguages.all;
    final q = _query.trim().toLowerCase();
    return AppLanguages.all
        .where((l) => l.englishName.toLowerCase().contains(q) || l.nativeName.contains(_query.trim()))
        .toList();
  }

  Future<void> _select(AppLanguage language) async {
    setState(() => _selectedCode = language.code);
    await AppLocaleScope.of(context).setLanguage(language.code);
    if (!mounted) return;
    Navigator.pop(context, language);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: AppColors.onSurface),
                  ),
                  Text(context.tr('language_screen_title'), style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: context.tr('language_search_hint'),
                  prefixIcon: const Icon(Icons.search, color: AppColors.onSurfaceVariant),
                  filled: true,
                  fillColor: AppColors.surfaceContainerLowest,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(color: AppColors.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: AppColors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: _filtered.isEmpty
                  ? Center(
                      child: Text(context.tr('common_no_results'), style: AppTextStyles.bodyMd()),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final language = _filtered[index];
                        final selected = language.code == _selectedCode;
                        return ListTile(
                          onTap: () => _select(language),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          title: Text(language.englishName, style: AppTextStyles.bodyLg()),
                          subtitle: Text(language.nativeName, style: AppTextStyles.bodyMd()),
                          trailing: selected
                              ? const Icon(Icons.check_circle, color: AppColors.primary)
                              : Icon(Icons.circle_outlined, color: AppColors.outlineVariant),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
