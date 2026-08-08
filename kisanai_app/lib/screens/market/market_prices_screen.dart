import 'package:flutter/material.dart';

import '../../l10n/app_locale.dart';
import '../../models/market_price_model.dart';
import '../../services/market_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Live market prices screen, wired to POST /market/price
/// (backend/services/market_service.py, backed by data/market_prices.json --
/// a real Agmarknet/data.gov.in style dataset of ~9800 mandi records).
class MarketPricesScreen extends StatefulWidget {
  const MarketPricesScreen({super.key});

  @override
  State<MarketPricesScreen> createState() => _MarketPricesScreenState();
}

class _MarketPricesScreenState extends State<MarketPricesScreen> {
  final _controller = TextEditingController(text: 'Rice');
  MarketPriceResult? _result;
  bool _loading = false;
  String? _error;

  // Canonical English names — always what gets sent to the backend.
  // Displayed to the user via context.trTerm() so tapping a chip in any
  // language still queries the right English commodity name.
  static const _quickCrops = ['Rice', 'Wheat', 'Onion', 'Potato', 'Tomato', 'Maize', 'Sugarcane'];

  @override
  void initState() {
    super.initState();
    _search();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search({String? commodity}) async {
    final query = (commodity ?? _controller.text).trim();
    if (query.isEmpty) return;
    if (commodity != null) _controller.text = commodity;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await MarketService.getPrices(commodity: query);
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: context.tr('market_hint'),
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
                  decoration: BoxDecoration(color: AppColors.primary, borderRadius: BorderRadius.circular(14)),
                  child: IconButton(
                    icon: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                          )
                        : const Icon(Icons.arrow_forward, color: AppColors.onPrimary),
                    onPressed: _loading ? null : () => _search(),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _quickCrops.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final crop = _quickCrops[index];
                  final selected = _controller.text.trim().toLowerCase() == crop.toLowerCase();
                  return ChoiceChip(
                    label: Text(context.trTerm(crop)),
                    selected: selected,
                    onSelected: (_) => _search(commodity: crop),
                    selectedColor: AppColors.primaryContainer,
                    backgroundColor: AppColors.surfaceContainerLow,
                    labelStyle: AppTextStyles.labelMd(color: selected ? AppColors.onPrimary : AppColors.onSurface),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide.none),
                  );
                },
              ),
            ),
          ),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_loading && _result == null) {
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
              TextButton(onPressed: () => _search(), child: Text(context.tr('common_retry'))),
            ],
          ),
        ),
      );
    }
    if (_result == null || !_result!.hasData) {
      return Center(
        child: Text(
          _result?.message ?? context.tr('market_prompt'),
          style: AppTextStyles.bodyMd(),
        ),
      );
    }

    final result = _result!;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _SummaryCard(result: result),
        const SizedBox(height: 12),
        Text(context.tr('market_markets_label'), style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        ...result.markets.map((m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MarketRecordTile(record: m),
            )),
      ],
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final MarketPriceResult result;
  const _SummaryCard({required this.result});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppColors.primaryContainer, AppColors.secondary]),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: commodity name + live badge
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  context.trTerm(result.commodity),
                  style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              _LiveBadge(live: result.live),
            ],
          ),
          const SizedBox(height: 12),

          // Today's price — full-width highlight row
          if (result.todayPrice != null) ...[
            _TodayPriceRow(price: result.todayPrice!),
            const SizedBox(height: 12),
            Divider(color: AppColors.onPrimary.withValues(alpha: 0.25), height: 1),
            const SizedBox(height: 12),
          ],

          // Overall stats: average / highest / lowest
          Row(
            children: [
              Expanded(child: _StatColumn(label: context.tr('market_average'), value: result.averagePrice)),
              Expanded(child: _StatColumn(label: context.tr('market_highest'), value: result.highestPrice)),
              Expanded(child: _StatColumn(label: context.tr('market_lowest'), value: result.lowestPrice)),
            ],
          ),

          // Monthly range row
          if (result.monthlyLowest != null && result.monthlyHighest != null) ...[
            const SizedBox(height: 12),
            Divider(color: AppColors.onPrimary.withValues(alpha: 0.25), height: 1),
            const SizedBox(height: 10),
            _MonthlyRangeRow(
              monthlyLowest: result.monthlyLowest!,
              monthlyHighest: result.monthlyHighest!,
            ),
          ],
        ],
      ),
    );
  }
}

/// Prominent row showing today's average market price.
class _TodayPriceRow extends StatelessWidget {
  final double price;
  const _TodayPriceRow({required this.price});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.today_rounded, color: AppColors.onPrimary.withValues(alpha: 0.9), size: 13),
              const SizedBox(width: 4),
              Text(
                "Avg Modal · Today",
                style: AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.9))
                    .copyWith(fontSize: 11),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '₹${price.toStringAsFixed(0)}',
          style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(
            fontWeight: FontWeight.w800,
            fontSize: 26,
          ),
        ),
        const SizedBox(width: 4),
        Text(
          '/qtl',
          style: AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.75))
              .copyWith(fontSize: 11),
        ),
      ],
    );
  }
}

/// Shows the monthly lowest and highest price range.
class _MonthlyRangeRow extends StatelessWidget {
  final double monthlyLowest;
  final double monthlyHighest;
  const _MonthlyRangeRow({required this.monthlyLowest, required this.monthlyHighest});

  @override
  Widget build(BuildContext context) {
    final labelStyle = AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.8))
        .copyWith(fontSize: 11);
    final valueStyle = AppTextStyles.labelLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.w700);

    return Row(
      children: [
        Icon(Icons.calendar_month_rounded, color: AppColors.onPrimary.withValues(alpha: 0.75), size: 14),
        const SizedBox(width: 6),
        Text('This month', style: labelStyle),
        const Spacer(),
        // Lowest this month
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('₹${monthlyLowest.toStringAsFixed(0)}', style: valueStyle),
            Text('Month Low', style: labelStyle),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text('—', style: AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.5))),
        ),
        // Highest this month
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('₹${monthlyHighest.toStringAsFixed(0)}', style: valueStyle),
            Text('Month High', style: labelStyle),
          ],
        ),
      ],
    );
  }
}

class _LiveBadge extends StatelessWidget {
  final bool live;
  const _LiveBadge({required this.live});

  @override
  Widget build(BuildContext context) {
    final color = live ? Colors.greenAccent.shade400 : Colors.amber.shade300;
    final label = live ? context.tr('market_live') : context.tr('market_cached');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Text(label, style: AppTextStyles.labelMd(color: AppColors.onPrimary).copyWith(fontSize: 11)),
        ],
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final double? value;
  const _StatColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('₹${value?.toStringAsFixed(0) ?? '—'}',
            style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.bold)),
        Text(label, style: AppTextStyles.labelMd(color: AppColors.onPrimary.withValues(alpha: 0.85))),
      ],
    );
  }
}

class _MarketRecordTile extends StatelessWidget {
  final MarketRecord record;
  const _MarketRecordTile({required this.record});

  @override
  Widget build(BuildContext context) {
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
            child: const Icon(Icons.storefront, color: AppColors.onSecondaryContainer),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(record.market, style: AppTextStyles.labelLg()),
                Text('${record.district}, ${record.state}', style: AppTextStyles.labelMd()),
                Text('${record.variety} · ${record.grade} · ${record.arrivalDate}',
                    style: AppTextStyles.labelMd().copyWith(fontSize: 11)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              // Modal price — most-traded price at this mandi (not avg of min+max)
              Text(
                '₹${record.modalPrice.toStringAsFixed(0)}',
                style: AppTextStyles.titleLg().copyWith(fontWeight: FontWeight.w700),
              ),
              // "Modal Price" badge
              Container(
                margin: const EdgeInsets.only(top: 2, bottom: 3),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.secondaryContainer,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  "Modal Price",
                  style: AppTextStyles.labelMd(color: AppColors.onSecondaryContainer)
                      .copyWith(fontSize: 9, fontWeight: FontWeight.w600),
                ),
              ),
              // Min–max traded range at this mandi
              Text(
                '₹${record.minPrice.toStringAsFixed(0)}–₹${record.maxPrice.toStringAsFixed(0)}',
                style: AppTextStyles.labelMd().copyWith(fontSize: 11),
              ),
            ],
          ),
        ],
      ),
    );
  }
}