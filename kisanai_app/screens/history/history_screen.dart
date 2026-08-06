import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/history_model.dart';
import '../../services/history_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Matches Stitch reports_history: filter chips, report cards with a type
/// badge, metadata line, tag chips, and preview / download / share actions.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<HistoryModel> history = [];
  final _filters = const ['All Reports', 'Yield Analysis', 'Soil Health', 'Drone Scans'];
  String _selectedFilter = 'All Reports';

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final data = await HistoryService.getHistory();
    setState(() => history = data.reversed.toList());
  }

  Future<void> clearHistory() async {
    await HistoryService.clearHistory();
    setState(() => history.clear());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("History cleared")));
  }

  Future<void> deleteItem(int index) async {
    history.removeAt(index);
    await HistoryService.saveHistory(history);
    setState(() {});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Report deleted")));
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
            child: Row(
              children: [
                Expanded(child: Text('Reports & Analysis', style: AppTextStyles.titleLg())),
                IconButton(
                  icon: const Icon(Icons.delete_forever_outlined, color: AppColors.error),
                  onPressed: history.isEmpty ? null : clearHistory,
                ),
              ],
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final f = _filters[i];
                final active = f == _selectedFilter;
                return ChoiceChip(
                  label: Text(f, style: AppTextStyles.labelMd(color: active ? AppColors.onSecondaryContainer : AppColors.onSurfaceVariant)),
                  selected: active,
                  selectedColor: AppColors.secondaryContainer,
                  backgroundColor: AppColors.surfaceContainerLow,
                  shape: StadiumBorder(side: BorderSide(color: active ? Colors.transparent : AppColors.outlineVariant)),
                  onSelected: (_) => setState(() => _selectedFilter = f),
                );
              },
            ),
          ),
          Expanded(
            child: history.isEmpty
                ? Center(child: Text('No reports found yet', style: AppTextStyles.bodyLg()))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    itemCount: history.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      final item = history[index];
                      return _ReportCard(item: item, onDelete: () => deleteItem(index));
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final HistoryModel item;
  final VoidCallback onDelete;
  const _ReportCard({required this.item, required this.onDelete});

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.file(
                  File(item.imagePath),
                  width: 52,
                  height: 52,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    width: 52,
                    height: 52,
                    color: AppColors.surfaceVariant,
                    child: const Icon(Icons.description_outlined, color: AppColors.onSurfaceVariant),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.crop, style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600)),
                    Text('Generated: ${item.date}', style: AppTextStyles.labelMd()),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: AppColors.onSurfaceVariant),
                onSelected: (value) {
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'preview', child: Text('Preview')),
                  PopupMenuItem(value: 'download', child: Text('Download')),
                  PopupMenuItem(value: 'share', child: Text('Share')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              Chip(
                label: Text(item.disease, style: AppTextStyles.labelMd()),
                backgroundColor: AppColors.surfaceContainerLow,
                side: BorderSide.none,
              ),
              Chip(
                label: Text('${item.confidence.toStringAsFixed(0)}% confidence', style: AppTextStyles.labelMd()),
                backgroundColor: AppColors.surfaceContainerLow,
                side: BorderSide.none,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _ActionText(Icons.visibility_outlined, 'Preview'),
              const SizedBox(width: 16),
              _ActionText(Icons.download_outlined, 'Download'),
              const SizedBox(width: 16),
              _ActionText(Icons.share_outlined, 'Share'),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActionText extends StatelessWidget {
  final IconData icon;
  final String label;
  const _ActionText(this.icon, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.primary),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.labelMd(color: AppColors.primary)),
      ],
    );
  }
}
