import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/scheme_model.dart';
import '../services/scheme_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_top_bar.dart';

/// Government schemes screen, wired to GET /schemes
/// (backend/services/scheme_service.py, backed by data/schemes.json).
///
/// Search runs server-side (backend matches name/description). Category
/// chips filter the already-fetched results client-side.
class AgriculturalSchemesScreen extends StatefulWidget {
  const AgriculturalSchemesScreen({super.key});

  @override
  State<AgriculturalSchemesScreen> createState() => _AgriculturalSchemesScreenState();
}

class _AgriculturalSchemesScreenState extends State<AgriculturalSchemesScreen> {
  String _selectedCategory = 'All Schemes';
  final _searchController = TextEditingController();

  List<SchemeModel> _schemes = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await SchemeService.getSchemes(search: _searchController.text.trim());
      setState(() => _schemes = results);
    } catch (e) {
      setState(() => _error = "Couldn't reach the KISANAI server. Check that the backend is running "
          "and ApiConfig.baseUrl matches your setup.\n\n$e");
    } finally {
      setState(() => _loading = false);
    }
  }

  List<String> get _categories {
    final cats = _schemes.map((s) => s.category).toSet().toList()..sort();
    return ['All Schemes', ...cats];
  }

  List<SchemeModel> get _filtered {
    if (_selectedCategory == 'All Schemes') return _schemes;
    return _schemes.where((s) => s.category == _selectedCategory).toList();
  }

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
                  controller: _searchController,
                  onSubmitted: (_) => _fetch(),
                  decoration: InputDecoration(
                    hintText: 'Search schemes',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(icon: const Icon(Icons.arrow_forward), onPressed: _fetch),
                    filled: true,
                    fillColor: AppColors.surfaceContainerLow,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
              ],
            ),
          ),
          if (!_loading && _error == null && _schemes.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: _categories.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  final cat = _categories[i];
                  final active = cat == _selectedCategory;
                  return ChoiceChip(
                    label: Text(cat, style: AppTextStyles.labelMd(color: active ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant)),
                    selected: active,
                    selectedColor: AppColors.secondaryContainer,
                    backgroundColor: AppColors.surfaceContainerLow,
                    shape: StadiumBorder(side: BorderSide(color: active ? Colors.transparent : AppColors.outlineVariant)),
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  );
                },
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, style: AppTextStyles.bodyMd(), textAlign: TextAlign.center),
              const SizedBox(height: 12),
              TextButton(onPressed: _fetch, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_filtered.isEmpty) {
      return Center(child: Text('No schemes found.', style: AppTextStyles.bodyMd()));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: _filtered.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _SchemeCard(scheme: _filtered[index]),
    );
  }
}

class _SchemeCard extends StatelessWidget {
  final SchemeModel scheme;
  const _SchemeCard({required this.scheme});

  Future<void> _openWebsite() async {
    if (scheme.website.isEmpty) return;
    final uri = Uri.tryParse(scheme.website);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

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
                child: const Icon(Icons.account_balance_outlined, color: AppColors.onPrimary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(scheme.name, style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.tertiaryContainer, borderRadius: BorderRadius.circular(20)),
                      child: Text(scheme.category, style: AppTextStyles.labelMd(color: AppColors.onTertiaryContainer)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(scheme.description, style: AppTextStyles.bodyMd()),
          const SizedBox(height: 8),
          _Block(icon: Icons.check_circle, label: 'Benefits', text: scheme.benefits, color: AppColors.secondary),
          const SizedBox(height: 6),
          _Block(icon: Icons.verified_user_outlined, label: 'Eligibility', text: scheme.eligibility, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: scheme.website.isEmpty ? null : _openWebsite,
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: AppColors.outlineVariant),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text('Visit Official Site', style: AppTextStyles.labelMd()),
            ),
          ),
        ],
      ),
    );
  }
}

class _Block extends StatelessWidget {
  final IconData icon;
  final String label;
  final String text;
  final Color color;
  const _Block({required this.icon, required this.label, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    if (text.isEmpty) return const SizedBox.shrink();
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
        Padding(
          padding: const EdgeInsets.only(left: 22, top: 2),
          child: Text(text, style: AppTextStyles.bodyMd()),
        ),
      ],
    );
  }
}
