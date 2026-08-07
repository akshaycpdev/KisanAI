import 'package:flutter/material.dart';

import '../../l10n/app_locale.dart';
import '../../models/fertilizer_recommendation_model.dart';
import '../../services/fertilizer_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Fertilizer recommendation screen, wired to POST /fertilizer/recommend.
///
/// Can be opened two ways:
///  1. With known crop/disease (e.g. pushed from the scan result screen) --
///     it fetches immediately.
///  2. With no arguments -- the user picks crop / disease / soil manually.
class FertilizerRecommendationScreen extends StatefulWidget {
  final String? crop;
  final String? disease;
  final String? soil;

  const FertilizerRecommendationScreen({
    super.key,
    this.crop,
    this.disease,
    this.soil,
  });

  @override
  State<FertilizerRecommendationScreen> createState() => _FertilizerRecommendationScreenState();
}

class _FertilizerRecommendationScreenState extends State<FertilizerRecommendationScreen> {
  static const _crops = ['Tomato', 'Potato', 'Rice', 'Wheat', 'Maize', 'Cotton'];
  static const _diseases = ['Leaf Mold', 'Early Blight', 'Late Blight', 'Healthy', 'Bacterial Spot'];
  static const _soils = ['Loamy', 'Sandy', 'Clay', 'Black', 'Red'];

  late String _crop = widget.crop ?? _crops.first;
  late String _disease = widget.disease ?? _diseases.first;
  late String _soil = widget.soil ?? _soils.first;

  FertilizerRecommendationModel? _result;
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.crop != null && widget.disease != null) {
      _fetch();
    }
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final result = await FertilizerService.recommend(
        crop: _crop,
        disease: _disease,
        soil: _soil,
      );
      setState(() => _result = result);
    } catch (e) {
      setState(() => _error = "Couldn't reach the KISANAI server. Check that the backend is running "
          "and ApiConfig.baseUrl matches your setup.\n\n$e");
    } finally {
      setState(() => _loading = false);
    }
  }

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
                    Text(context.tr('fertilizer_title'), style: AppTextStyles.titleLg()),
                  ],
                ),
                const SizedBox(height: 8),
                _SelectorBar(
                  crop: _crop,
                  disease: _disease,
                  soil: _soil,
                  crops: _crops,
                  diseases: _diseases,
                  soils: _soils,
                  onCropChanged: (v) => setState(() => _crop = v),
                  onDiseaseChanged: (v) => setState(() => _disease = v),
                  onSoilChanged: (v) => setState(() => _soil = v),
                  onSearch: _fetch,
                  loading: _loading,
                ),
                const SizedBox(height: 16),
                if (_loading) const Center(child: Padding(padding: EdgeInsets.all(32), child: CircularProgressIndicator())),
                if (!_loading && _error != null) _ErrorCard(message: _error!, onRetry: _fetch),
                if (!_loading && _error == null && _result != null) _ResultView(result: _result!),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorBar extends StatelessWidget {
  final String crop;
  final String disease;
  final String soil;
  final List<String> crops;
  final List<String> diseases;
  final List<String> soils;
  final ValueChanged<String> onCropChanged;
  final ValueChanged<String> onDiseaseChanged;
  final ValueChanged<String> onSoilChanged;
  final VoidCallback onSearch;
  final bool loading;

  const _SelectorBar({
    required this.crop,
    required this.disease,
    required this.soil,
    required this.crops,
    required this.diseases,
    required this.soils,
    required this.onCropChanged,
    required this.onDiseaseChanged,
    required this.onSoilChanged,
    required this.onSearch,
    required this.loading,
  });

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
          Text(context.tr('fertilizer_get_recommendation'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: _Dropdown(label: context.tr('fertilizer_crop_label'), value: crop, items: crops, onChanged: onCropChanged)),
              const SizedBox(width: 8),
              Expanded(child: _Dropdown(label: context.tr('fertilizer_disease_label'), value: disease, items: diseases, onChanged: onDiseaseChanged)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(child: _Dropdown(label: context.tr('fertilizer_soil_label'), value: soil, items: soils, onChanged: onSoilChanged)),
              const SizedBox(width: 8),
              SizedBox(
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: loading ? null : onSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  icon: const Icon(Icons.search, size: 18),
                  label: Text(context.tr('common_search'), style: AppTextStyles.labelMd(color: AppColors.onPrimary)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Dropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onChanged;

  const _Dropdown({required this.label, required this.value, required this.items, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        filled: true,
        fillColor: AppColors.surfaceContainerLow,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
      items: items
          .map((e) => DropdownMenuItem(value: e, child: Text(context.trTerm(e), overflow: TextOverflow.ellipsis)))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorCard({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Container(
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
          Text(message, style: AppTextStyles.bodyMd(color: AppColors.onErrorContainer)),
          const SizedBox(height: 10),
          TextButton(onPressed: onRetry, child: Text(context.tr('common_retry'))),
        ],
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  final FertilizerRecommendationModel result;
  const _ResultView({required this.result});

  @override
  Widget build(BuildContext context) {
    if (!result.hasRecommendation) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          result.message ?? 'No fertilizer recommendation found for this combination.',
          style: AppTextStyles.bodyMd(),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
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
              Text('${context.trTerm(result.crop ?? '')} · ${context.trTerm(result.disease ?? '')}',
                  style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.bold)),
              Text('${context.tr('fertilizer_soil_label')}: ${context.trTerm(result.soil ?? '')}', style: AppTextStyles.bodyMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
              const SizedBox(height: 8),
              Text(result.fertilizer ?? '', style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
              if (result.reason != null)
                Text(result.reason!, style: AppTextStyles.bodyMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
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
                title: context.tr('fertilizer_dosage'),
                value: result.dose ?? '—',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DetailTile(
                icon: Icons.calendar_month_outlined,
                title: context.tr('fertilizer_frequency'),
                value: result.frequency ?? '—',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (result.organic != null)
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
                      Text(context.tr('fertilizer_organic_alt'), style: AppTextStyles.labelLg()),
                      Text(result.organic!, style: AppTextStyles.bodyMd()),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DetailTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  const _DetailTile({required this.icon, required this.title, required this.value});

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
          Text(value, style: AppTextStyles.titleLg()),
        ],
      ),
    );
  }
}
