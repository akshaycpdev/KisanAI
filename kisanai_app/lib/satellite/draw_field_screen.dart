import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../models/satellite_model.dart';
import '../services/location_service.dart';
import '../services/satellite_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Field-boundary drawing screen — real satellite imagery edition.
///
/// Previously this screen drew on a plain painted canvas with a hard-coded
/// bounding box (all of India) and made up fake [lng, lat] coordinates from
/// wherever the user happened to tap. That meant:
///   - the polygon had nothing to do with the farmer's actual field,
///   - every farmer, regardless of where they live, mapped onto the same
///     68–98°E / 8–38°N box, and
///   - the coordinates sent to Agromonitoring were essentially random.
///
/// This version shows a real satellite basemap (Esri World Imagery — free,
/// no API key required, and already how `flutter_map` is used elsewhere in
/// this app, see `screens/shops/nearby_shops_map_screen.dart`), centred on
/// the farmer's actual GPS location. The farmer pans/zooms to their real
/// field, taps its corners on the actual imagery, and can drag a corner to
/// fine-tune it before saving. The lat/lng we send to the backend now come
/// straight from the map, not from a normalised-canvas guess.
///
/// Usage (unchanged):
///   final polygon = await Navigator.push(
///     context,
///     MaterialPageRoute(
///       builder: (_) => DrawFieldScreen(userId: currentUser.id.toString()),
///     ),
///   );
class DrawFieldScreen extends StatefulWidget {
  final String userId;

  const DrawFieldScreen({super.key, required this.userId});

  @override
  State<DrawFieldScreen> createState() => _DrawFieldScreenState();
}

enum _LoadState { locating, locationDenied, ready }

class _DrawFieldScreenState extends State<DrawFieldScreen> {
  final MapController _mapController = MapController();
  final GlobalKey _mapKey = GlobalKey();
  final List<LatLng> _points = [];
  final _nameController = TextEditingController();

  _LoadState _state = _LoadState.locating;
  bool _isSaving = false;
  LatLng? _center;

  // Index of a point currently being dragged to fine-tune, or null.
  int? _draggingIndex;

  /// Converts a global (screen) drag position into a map [LatLng], using
  /// the map widget's own render box so it works regardless of where the
  /// map sits on screen (below the app bar, padded, etc).
  LatLng? _globalToLatLng(Offset globalPosition) {
    final renderObject = _mapKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox) return null;
    final local = renderObject.globalToLocal(globalPosition);
    return _mapController.camera.pointToLatLng(math.Point(local.dx, local.dy));
  }

  @override
  void initState() {
    super.initState();
    _locateAndCenter();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _locateAndCenter() async {
    setState(() => _state = _LoadState.locating);
    final Position? position = await LocationService.getLocation();

    if (!mounted) return;

    if (position == null) {
      setState(() => _state = _LoadState.locationDenied);
      return;
    }

    setState(() {
      _center = LatLng(position.latitude, position.longitude);
      _state = _LoadState.ready;
    });
  }

  // ── Point editing ─────────────────────────────────────────────────────

  void _addPoint(LatLng point) {
    setState(() => _points.add(point));
  }

  void _undoLastPoint() {
    if (_points.isEmpty) return;
    setState(() => _points.removeLast());
  }

  void _clearAll() => setState(() => _points.clear());

  void _dragPoint(int index, LatLng newPosition) {
    setState(() => _points[index] = newPosition);
  }

  // ── Save ─────────────────────────────────────────────────────────────

  Future<void> _saveField() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnack("Please enter a name for your field.");
      return;
    }
    if (_points.length < 3) {
      _showSnack("Tap at least 3 corners on the satellite image to mark your field boundary.");
      return;
    }

    setState(() => _isSaving = true);

    try {
      // Agromonitoring expects [lng, lat] pairs, with the ring closed
      // (first point repeated at the end).
      final coords = _points
          .map((p) => [
                double.parse(p.longitude.toStringAsFixed(6)),
                double.parse(p.latitude.toStringAsFixed(6)),
              ])
          .toList();
      coords.add(coords.first);

      final polygon = await SatelliteService.createPolygon(
        userId: widget.userId,
        name: name,
        coordinates: coords,
      );

      if (!mounted) return;
      _showSnack("Field '${polygon.name}' saved! 🌾");
      await Future.delayed(const Duration(milliseconds: 800));
      if (!mounted) return;
      Navigator.of(context).pop(polygon);
    } catch (e) {
      if (!mounted) return;
      _showSnack("Could not save field: $e");
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  // ── UI ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        leading: const BackButton(color: AppColors.onSurface),
        title: Text('Draw Your Field', style: AppTextStyles.titleLg()),
        actions: [
          if (_points.isNotEmpty)
            TextButton(
              onPressed: _undoLastPoint,
              child: Text('Undo', style: AppTextStyles.labelLg(color: AppColors.primary)),
            ),
          if (_points.length > 1)
            TextButton(
              onPressed: _clearAll,
              child: Text('Clear', style: AppTextStyles.labelLg(color: AppColors.error)),
            ),
        ],
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    switch (_state) {
      case _LoadState.locating:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 12),
              Text("Finding your farm's location…"),
            ],
          ),
        );

      case _LoadState.locationDenied:
        return _MessageState(
          icon: Icons.location_off,
          title: "Location access needed",
          message: "KISANAI needs your location to show the satellite view of "
              "your actual farm. Please allow location access in Settings and try again.",
          actionLabel: "Try again",
          onAction: _locateAndCenter,
        );

      case _LoadState.ready:
        return _buildEditor();
    }
  }

  Widget _buildEditor() {
    return Column(
      children: [
        // ── Instructions ────────────────────────────────────────────
        Container(
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.primaryContainer.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline, color: AppColors.primary, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pan and zoom to your field on the satellite image, then tap '
                  'each corner of your farm. Drag a pin to adjust it. Add at '
                  'least 3 points then save.',
                  style: AppTextStyles.bodyMd(),
                ),
              ),
            ],
          ),
        ),

        // ── Point counter ───────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              const Icon(Icons.place_outlined, color: AppColors.primary, size: 16),
              const SizedBox(width: 4),
              Text(
                '${_points.length} point${_points.length == 1 ? '' : 's'} marked'
                '${_points.length >= 3 ? ' ✅' : ' (need ${3 - _points.length} more)'}',
                style: AppTextStyles.labelMd(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),

        // ── Satellite map ───────────────────────────────────────────
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  FlutterMap(
                    key: _mapKey,
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _center!,
                      initialZoom: 17, // close enough to make out field edges
                      minZoom: 3,
                      maxZoom: 20,
                      onTap: (tapPosition, point) => _addPoint(point),
                      // Corner pins handle their own drag gestures; while one
                      // is active we don't want the map itself to pan.
                      interactionOptions: InteractionOptions(
                        flags: _draggingIndex == null
                            ? InteractiveFlag.all
                            : InteractiveFlag.none,
                      ),
                    ),
                    children: [
                      // Esri World Imagery — real satellite/aerial photography,
                      // free to use, no API key needed.
                      TileLayer(
                        urlTemplate:
                            "https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}",
                        userAgentPackageName: "com.kisanai.agriai_app",
                      ),
                      if (_points.length >= 3)
                        PolygonLayer(
                          polygons: [
                            Polygon(
                              points: _points,
                              color: AppColors.primary.withValues(alpha: 0.25),
                              borderColor: AppColors.primary,
                              borderStrokeWidth: 2.5,
                            ),
                          ],
                        ),
                      if (_points.length == 2)
                        PolylineLayer(
                          polylines: [
                            Polyline(
                              points: _points,
                              color: AppColors.primary,
                              strokeWidth: 2.5,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: [
                          for (int i = 0; i < _points.length; i++)
                            Marker(
                              point: _points[i],
                              width: 36,
                              height: 36,
                              child: GestureDetector(
                                onPanStart: (_) => setState(() => _draggingIndex = i),
                                onPanUpdate: (details) {
                                  final newPoint = _globalToLatLng(details.globalPosition);
                                  if (newPoint != null) _dragPoint(i, newPoint);
                                },
                                onPanEnd: (_) => setState(() => _draggingIndex = null),
                                child: _CornerPin(
                                  index: i + 1,
                                  highlighted: _draggingIndex == i,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const RichAttributionWidget(
                        attributions: [
                          TextSourceAttribution("Esri, Maxar, Earthstar Geographics"),
                        ],
                      ),
                    ],
                  ),

                  // Recenter-on-me button.
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: FloatingActionButton.small(
                      heroTag: 'recenter',
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary,
                      onPressed: () async {
                        final pos = await LocationService.getLocation();
                        if (pos != null) {
                          _mapController.move(
                            LatLng(pos.latitude, pos.longitude),
                            _mapController.camera.zoom,
                          );
                        }
                      },
                      child: const Icon(Icons.my_location),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ── Field name input ─────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: 'Field name (e.g. "North Paddy Field")',
              prefixIcon: const Icon(Icons.grass_outlined),
              filled: true,
              fillColor: AppColors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ── Save button ───────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton.icon(
              onPressed: (_points.length >= 3 && !_isSaving) ? _saveField : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                disabledBackgroundColor: AppColors.primary.withValues(alpha: 0.4),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.onPrimary),
                    )
                  : const Icon(Icons.save_outlined),
              label: Text(
                _isSaving ? 'Saving...' : 'Save Field',
                style: AppTextStyles.labelLg(color: AppColors.onPrimary),
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }
}

class _CornerPin extends StatelessWidget {
  final int index;
  final bool highlighted;

  const _CornerPin({required this.index, required this.highlighted});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: highlighted ? AppColors.primary.withValues(alpha: 0.8) : AppColors.primary,
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
      ),
      alignment: Alignment.center,
      child: Text(
        '$index',
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: AppColors.onSurfaceVariant),
            const SizedBox(height: 12),
            Text(title, style: AppTextStyles.titleLg(), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: AppTextStyles.bodyMd(), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: onAction, child: Text(actionLabel)),
          ],
        ),
      ),
    );
  }
}