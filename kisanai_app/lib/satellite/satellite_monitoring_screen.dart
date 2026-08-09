import 'package:flutter/material.dart';

import '../models/satellite_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/satellite_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../widgets/app_top_bar.dart';
import 'draw_field_screen.dart'; // Fix 1

class SatelliteMonitoringScreen extends StatefulWidget {
  const SatelliteMonitoringScreen({super.key});

  @override
  State<SatelliteMonitoringScreen> createState() =>
      _SatelliteMonitoringScreenState();
}

class _SatelliteMonitoringScreenState
    extends State<SatelliteMonitoringScreen> {
  bool _loadingFields = true;
  bool _loadingImagery = false;
  String? _fieldsError;

  // Fix 2 & 3: keep track of the logged-in farmer
  UserModel? _currentUser;

  List<SatellitePolygon> _fields = [];
  SatellitePolygon? _selectedField;

  SatelliteImagerySearchResult? _imagery;
  SatelliteImage? _selectedImage;
  bool _ndviView = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    // Fix 2 & 3: load the signed-in farmer before fetching polygons
    _currentUser = await AuthService.getCurrentUser();
    await _loadFields();
  }

  Future<void> _loadFields() async {
    setState(() {
      _loadingFields = true;
      _fieldsError = null;
    });

    try {
      // Fix 3 — pass user_id so we only get THIS farmer's polygons
      final userId = _currentUser?.id.toString() ?? "guest";
      final fields = await SatelliteService.listPolygons(userId: userId);
      setState(() {
        _fields = fields;
        _selectedField = fields.isNotEmpty ? fields.first : null;
      });
      if (_selectedField != null) {
        await _loadImagery(_selectedField!.id);
      }
    } catch (e) {
      setState(() => _fieldsError = e.toString());
    }

    if (mounted) setState(() => _loadingFields = false);
  }

  Future<void> _loadImagery(String polygonId) async {
    setState(() {
      _loadingImagery = true;
      _imagery = null;
    });

    try {
      final userId = _currentUser?.id.toString() ?? "guest";
      final result = await SatelliteService.getImagery(
        userId: userId,
        polygonId: polygonId,
      );
      setState(() {
        _imagery = result;
        _selectedImage = result.latest;
      });
    } catch (e) {
      // No imagery yet for newly-drawn fields — fall through to placeholder.
      debugPrint('[SatelliteMonitoring] imagery fetch failed: $e');
    }

    if (mounted) setState(() => _loadingImagery = false);
  }

  // Fix 1 — open the field drawing screen and reload when farmer saves a field
  Future<void> _openDrawScreen() async {
    if (_currentUser == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Please log in to register your own fields.')),
      );
      return;
    }

    final newPolygon = await Navigator.push<SatellitePolygon>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            DrawFieldScreen(userId: _currentUser!.id.toString()),
      ),
    );

    // If farmer successfully drew and saved a field, reload the list
    if (newPolygon != null) {
      await _loadFields();
    }
  }

  void _openFullScreen() {
    final images = _imagery?.images ?? [];
    if (images.isEmpty || _selectedImage == null) return;
    final startIndex = images.indexOf(_selectedImage!);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _FullScreenImageViewer(
          images: images,
          initialIndex: startIndex < 0 ? images.length - 1 : startIndex,
          initialNdviView: _ndviView,
        ),
      ),
    );
  }

  SatelliteImage? get _latestImage => _selectedImage;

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
                Text('Satellite Monitoring',
                    style: AppTextStyles.titleLg()),
                Text('Real-time telemetry & field health',
                    style: AppTextStyles.bodyMd()),
                const SizedBox(height: 12),

                if (_loadingFields)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (_fieldsError != null)
                  _ErrorCard(
                      message: _fieldsError!, onRetry: _loadFields)
                else ...[
                  if (_fields.isEmpty)
                    _EmptyFieldsCard(onDraw: _openDrawScreen)
                  else ...[
                    _buildFieldSelector(),
                    const SizedBox(height: 16),
                    _buildAnalysisCard(),
                    const SizedBox(height: 16),
                    _buildHealthGauge(),
                    const SizedBox(height: 16),
                    _buildTelemetryGrid(),
                    const SizedBox(height: 16),

                    // Refresh imagery button
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: _selectedField == null
                            ? null
                            : () => _loadImagery(_selectedField!.id),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        icon: const Icon(Icons.refresh),
                        label: Text('Refresh Imagery',
                            style: AppTextStyles.labelLg(
                                color: AppColors.onPrimary)),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],

                  // Fix 1 — always show "Add new field" button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: OutlinedButton.icon(
                      onPressed: _openDrawScreen,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      icon: const Icon(Icons.add_location_alt_outlined),
                      label: Text('Add New Field',
                          style:
                              AppTextStyles.labelLg(color: AppColors.primary)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFieldSelector() {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<SatellitePolygon>(
          value: _selectedField,
          isExpanded: true,
          icon: const Icon(Icons.expand_more),
          items: _fields
              .map((f) => DropdownMenuItem(
                  value: f,
                  child: Text(f.name,
                      style: AppTextStyles.bodyLg())))
              .toList(),
          onChanged: (v) {
            if (v == null) return;
            setState(() => _selectedField = v);
            _loadImagery(v.id);
          },
        ),
      ),
    );
  }

  Widget _buildAnalysisCard() {
    final imageUrl =
        _ndviView ? _latestImage?.ndviUrl : _latestImage?.trueColorUrl;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.satellite_alt_outlined,
                      color: AppColors.primary, size: 18),
                  const SizedBox(width: 6),
                  Text('Multispectral Field Analysis',
                      style: AppTextStyles.labelLg()),
                ],
              ),
              Container(
                decoration: BoxDecoration(
                    color: AppColors.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ToggleButton('NDVI', _ndviView,
                        () => setState(() => _ndviView = true)),
                    _ToggleButton('RGB', !_ndviView,
                        () => setState(() => _ndviView = false)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: imageUrl != null ? _openFullScreen : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 260,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: AppColors.surfaceContainerHigh,
                  gradient: imageUrl == null
                      ? LinearGradient(
                          colors: _ndviView
                              ? [
                                  AppColors.secondary,
                                  AppColors.warning,
                                  AppColors.error
                                ]
                              : [
                                  AppColors.tertiary,
                                  AppColors.secondaryContainer,
                                  AppColors.primaryContainer
                                ],
                        )
                      : null,
                ),
                child: _loadingImagery
                    ? const Center(child: CircularProgressIndicator())
                    : (imageUrl != null
                        ? Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.network(
                                imageUrl,
                                fit: BoxFit.contain,
                                loadingBuilder: (context, child, progress) {
                                  if (progress == null) return child;
                                  return const Center(
                                      child: CircularProgressIndicator());
                                },
                                errorBuilder: (_, __, ___) => const Center(
                                  child: Icon(Icons.grain,
                                      size: 40, color: Colors.white70),
                                ),
                              ),
                              Positioned(
                                right: 10,
                                bottom: 10,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.black
                                        .withValues(alpha: 0.55),
                                    borderRadius:
                                        BorderRadius.circular(8),
                                  ),
                                  child: const Icon(Icons.fullscreen,
                                      size: 20, color: Colors.white),
                                ),
                              ),
                            ],
                          )
                        : Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                    Icons.satellite_alt_outlined,
                                    size: 32,
                                    color: Colors.white70),
                                const SizedBox(height: 6),
                                Text(
                                  'No recent imagery for this field yet',
                                  style: AppTextStyles.labelMd(
                                      color: Colors.white70),
                                ),
                              ],
                            ),
                          )),
              ),
            ),
          ),
          if (imageUrl != null) ...[
            const SizedBox(height: 6),
            Center(
              child: Text('Tap image to view full-screen',
                  style: AppTextStyles.labelMd()),
            ),
          ],
          if ((_imagery?.images.length ?? 0) > 1) ...[
            const SizedBox(height: 12),
            _buildDateStrip(),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _LegendDot(AppColors.secondary, 'Optimal'),
              _LegendDot(AppColors.warning, 'Stressed'),
              _LegendDot(AppColors.error, 'Critical'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHealthGauge() {
    final cloudCover = _latestImage?.cloudCoverPct;
    final hasData = _latestImage != null;
    final gaugeValue =
        hasData ? (1 - ((cloudCover ?? 0) / 100)).clamp(0.0, 1.0) : 0.0;
    final updatedLabel = _latestImage?.dateTime != null
        ? _timeAgo(_latestImage!.dateTime!)
        : 'No data yet';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Text('Imagery Clarity',
              style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
          const SizedBox(height: 8),
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 96,
                height: 96,
                child: CircularProgressIndicator(
                  value: hasData ? gaugeValue : null,
                  strokeWidth: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.25),
                  valueColor:
                      const AlwaysStoppedAnimation(Colors.white),
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hasData ? '${(gaugeValue * 100).round()}' : '--',
                    style: AppTextStyles.headlineLg(
                        color: AppColors.onPrimary),
                  ),
                  Text(
                    hasData
                        ? (cloudCover != null
                            ? '${cloudCover.toStringAsFixed(0)}% cloud'
                            : 'Clear')
                        : 'Pending',
                    style: AppTextStyles.labelMd(
                        color: AppColors.onPrimary),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text('Updated: $updatedLabel',
              style: AppTextStyles.labelMd(
                  color:
                      AppColors.onPrimary.withValues(alpha: 0.85))),
        ],
      ),
    );
  }

  Widget _buildTelemetryGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _TelemetryTile(
          Icons.cloud_outlined,
          _latestImage?.cloudCoverPct != null
              ? '${_latestImage!.cloudCoverPct!.toStringAsFixed(0)}%'
              : '--',
          'Cloud Cover',
        ),
        _TelemetryTile(
          Icons.image_outlined,
          '${_imagery?.images.length ?? 0}',
          'Images (30d)',
        ),
        const _TelemetryTile(Icons.thermostat, '--', 'Surface Temp'),
        const _TelemetryTile(Icons.air, '--', 'Soil Moisture'),
      ],
    );
  }

  Widget _buildDateStrip() {
    final images = _imagery?.images ?? [];
    return SizedBox(
      height: 64,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: images.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final image = images[images.length - 1 - index];
          final isSelected = image == _selectedImage;
          final thumbUrl =
              _ndviView ? image.ndviUrl : image.trueColorUrl;

          return GestureDetector(
            onTap: () => setState(() => _selectedImage = image),
            child: Container(
              width: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.outlineVariant.withValues(alpha: 0.3),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(9)),
                      child: thumbUrl != null
                          ? Image.network(thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                  color: AppColors.surfaceContainerHigh))
                          : Container(
                              color: AppColors.surfaceContainerHigh),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 2),
                    child: Text(
                      image.dateTime != null
                          ? '${image.dateTime!.day}/${image.dateTime!.month}'
                          : '--',
                      style: AppTextStyles.labelMd()
                          .copyWith(fontSize: 10),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  static String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inDays > 0) return '${diff.inDays}d ago';
    if (diff.inHours > 0) return '${diff.inHours}h ago';
    if (diff.inMinutes > 0) return '${diff.inMinutes}m ago';
    return 'just now';
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _EmptyFieldsCard extends StatelessWidget {
  final VoidCallback onDraw;
  const _EmptyFieldsCard({required this.onDraw});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Icon(Icons.satellite_alt_outlined,
              size: 40, color: AppColors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text('No fields registered yet',
              style: AppTextStyles.labelLg(), textAlign: TextAlign.center),
          const SizedBox(height: 6),
          Text(
            'Draw your farm boundary to start tracking satellite imagery and crop health.',
            style: AppTextStyles.bodyMd(),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: onDraw,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.onPrimary,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text('Draw My Field',
                style: AppTextStyles.labelLg(color: AppColors.onPrimary)),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.errorContainer.withValues(alpha: 0.4),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          const Icon(Icons.error_outline,
              size: 32, color: AppColors.error),
          const SizedBox(height: 10),
          Text("Couldn't load satellite data",
              style: AppTextStyles.labelLg(),
              textAlign: TextAlign.center),
          const SizedBox(height: 4),
          Text(message,
              style: AppTextStyles.bodyMd(),
              textAlign: TextAlign.center),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}

class _ToggleButton extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _ToggleButton(this.label, this.active, this.onTap);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: AppTextStyles.labelMd(
                color: active
                    ? AppColors.onPrimary
                    : AppColors.onSurfaceVariant)),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  const _LegendDot(this.color, this.label);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 8,
            height: 8,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 4),
        Text(label, style: AppTextStyles.labelMd()),
      ],
    );
  }
}

class _TelemetryTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _TelemetryTile(this.icon, this.value, this.label);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
            color: AppColors.outlineVariant.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.tertiary, size: 20),
          const Spacer(),
          Text(value, style: AppTextStyles.titleLg()),
          Text(label, style: AppTextStyles.labelMd()),
        ],
      ),
    );
  }
}

class _FullScreenImageViewer extends StatefulWidget {
  final List<SatelliteImage> images;
  final int initialIndex;
  final bool initialNdviView;

  const _FullScreenImageViewer({
    required this.images,
    required this.initialIndex,
    required this.initialNdviView,
  });

  @override
  State<_FullScreenImageViewer> createState() =>
      _FullScreenImageViewerState();
}

class _FullScreenImageViewerState
    extends State<_FullScreenImageViewer> {
  late int _index;
  late bool _ndviView;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
    _ndviView = widget.initialNdviView;
  }

  SatelliteImage get _current => widget.images[_index];

  @override
  Widget build(BuildContext context) {
    final imageUrl =
        _ndviView ? _current.ndviUrl : _current.trueColorUrl;
    final dateLabel = _current.dateTime != null
        ? '${_current.dateTime!.day}/${_current.dateTime!.month}/${_current.dateTime!.year}'
        : 'Unknown date';

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(dateLabel,
            style: const TextStyle(color: Colors.white)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Center(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  color: Colors.white12,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ToggleButton('NDVI', _ndviView,
                        () => setState(() => _ndviView = true)),
                    _ToggleButton('RGB', !_ndviView,
                        () => setState(() => _ndviView = false)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          Center(
            child: imageUrl != null
                ? InteractiveViewer(
                    minScale: 0.5,
                    maxScale: 5,
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) => const Icon(
                          Icons.broken_image,
                          color: Colors.white54,
                          size: 48),
                    ),
                  )
                : const Text('No image available for this date',
                    style: TextStyle(color: Colors.white70)),
          ),
          if (widget.images.length > 1) ...[
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.chevron_left,
                      color: Colors.white, size: 36),
                  onPressed: _index > 0
                      ? () => setState(() => _index--)
                      : null,
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  icon: const Icon(Icons.chevron_right,
                      color: Colors.white, size: 36),
                  onPressed: _index < widget.images.length - 1
                      ? () => setState(() => _index++)
                      : null,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
