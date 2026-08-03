import 'package:flutter/material.dart';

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

  Future<void> _search() async {
    final commodity = _controller.text.trim();
    if (commodity.isEmpty) return;

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await MarketService.getPrices(commodity: commodity);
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
                      hintText: 'Search crop, e.g. Rice, Wheat, Onion',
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
                    onPressed: _loading ? null : _search,
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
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
              TextButton(onPressed: _search, child: const Text('Retry')),
            ],
          ),
        ),
      );
    }
    if (_result == null || !_result!.hasData) {
      return Center(
        child: Text(
          _result?.message ?? 'Search for a commodity to see live mandi prices.',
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
        Text('Markets', style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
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
          Text(result.commodity, style: AppTextStyles.titleLg(color: AppColors.onPrimary).copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _StatColumn(label: 'Average', value: result.averagePrice)),
              Expanded(child: _StatColumn(label: 'Highest', value: result.highestPrice)),
              Expanded(child: _StatColumn(label: 'Lowest', value: result.lowestPrice)),
            ],
          ),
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('₹${record.modalPrice.toStringAsFixed(0)}', style: AppTextStyles.titleLg()),
              Text('₹${record.minPrice.toStringAsFixed(0)}–₹${record.maxPrice.toStringAsFixed(0)}',
                  style: AppTextStyles.labelMd()),
            ],
          ),
        ],
      ),
    );
  }
}
