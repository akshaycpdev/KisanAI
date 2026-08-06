import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/maps_model.dart';
import '../../services/backend_maps_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/app_top_bar.dart';

/// Full interactive map (OpenStreetMap tiles via CARTO, free — no API key)
/// showing the farmer's current location and nearby agri/fertilizer/farm
/// shops, sourced from POST /maps/nearby-shops on the KISANAI backend
/// (which itself queries the free OSM Overpass API).
class NearbyShopsMapScreen extends StatefulWidget {
  const NearbyShopsMapScreen({super.key});

  @override
  State<NearbyShopsMapScreen> createState() => _NearbyShopsMapScreenState();
}

class _NearbyShopsMapScreenState extends State<NearbyShopsMapScreen> {
  final MapController _mapController = MapController();

  bool _loading = true;
  String? _error;

  LatLng? _userLocation;
  List<NearbyShop> _shops = [];
  NearbyShop? _selectedShop;

  // Free OSM raster tiles via CARTO — no API key, no signup required.
  // Attribution to both CARTO and OpenStreetMap is required and shown
  // via RichAttributionWidget below (a condition of the free tier).
  static const String _tileUrlTemplate =
      "https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png";
  static const List<String> _tileSubdomains = ['a', 'b', 'c', 'd'];

  @override
  void initState() {
    super.initState();
    _loadEverything();
  }

  Future<void> _loadEverything() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final position = await _getCurrentPosition();
      final userLatLng = LatLng(position.latitude, position.longitude);

      final result = await BackendMapsService.nearbyShops(
        latitude: position.latitude,
        longitude: position.longitude,
        radiusM: 5000,
        keyword: "fertilizer shop",
      );

      setState(() {
        _userLocation = userLatLng;
        _shops = result.shops;
        _loading = false;
      });

      // Center the map on the user once everything's loaded.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _mapController.move(userLatLng, 14);
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<Position> _getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception(
          "Location services are turned off. Please enable location and try again.");
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception("Location permission denied.");
      }
    }
    if (permission == LocationPermission.deniedForever) {
      throw Exception(
          "Location permission permanently denied. Enable it from app settings.");
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<void> _openInExternalMaps(NearbyShop shop) async {
    final uri = Uri.parse(
      "https://www.openstreetmap.org/?mlat=${shop.latitude}&mlon=${shop.longitude}#map=18/${shop.latitude}/${shop.longitude}",
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      appBar: const AppTopBar(showAvatar: false),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Nearby Shops", style: AppTextStyles.headlineLg()),
                  const SizedBox(height: 4),
                  Text(
                    "Agri, fertilizer & farm supply shops around you",
                    style: AppTextStyles.bodyMd(),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return _ErrorState(message: _error!, onRetry: _loadEverything);
    }

    if (_userLocation == null) {
      return const SizedBox.shrink();
    }

    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _userLocation!,
            initialZoom: 14,
            onTap: (_, __) => setState(() => _selectedShop = null),
          ),
          children: [
            TileLayer(
              urlTemplate: _tileUrlTemplate,
              subdomains: _tileSubdomains,
              userAgentPackageName: "com.kisanai.agriai_app",
            ),
            MarkerLayer(
              markers: [
                // The farmer's own location.
                Marker(
                  point: _userLocation!,
                  width: 44,
                  height: 44,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.primary,
                      border: Border.all(color: AppColors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.person, color: Colors.white, size: 20),
                  ),
                ),
                // Nearby shops.
                for (final shop in _shops)
                  Marker(
                    point: LatLng(shop.latitude, shop.longitude),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedShop = shop),
                      child: Icon(
                        Icons.storefront,
                        color: _selectedShop == shop
                            ? AppColors.error
                            : AppColors.secondary,
                        size: 36,
                        shadows: const [
                          Shadow(color: Colors.black26, blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            // Required attribution for CARTO + OpenStreetMap free tiles.
            RichAttributionWidget(
              attributions: [
                TextSourceAttribution(
                  '© OpenStreetMap contributors, © CARTO',
                  onTap: () => launchUrl(
                    Uri.parse('https://www.openstreetmap.org/copyright'),
                  ),
                ),
              ],
            ),
          ],
        ),

        if (_shops.isEmpty)
          Positioned(
            top: 12,
            left: 16,
            right: 16,
            child: _InfoBanner(
              text: "No agri/fertilizer shops found within 5 km on OpenStreetMap yet.",
            ),
          ),

        if (_selectedShop != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _ShopCard(
              shop: _selectedShop!,
              onDirections: () => _openInExternalMaps(_selectedShop!),
              onClose: () => setState(() => _selectedShop = null),
            ),
          ),

        Positioned(
          right: 16,
          bottom: _selectedShop != null ? 160 : 16,
          child: FloatingActionButton.small(
            heroTag: "recenter",
            backgroundColor: AppColors.card,
            foregroundColor: AppColors.primary,
            onPressed: () {
              if (_userLocation != null) {
                _mapController.move(_userLocation!, 14);
              }
            },
            child: const Icon(Icons.my_location),
          ),
        ),
      ],
    );
  }
}

class _ShopCard extends StatelessWidget {
  final NearbyShop shop;
  final VoidCallback onDirections;
  final VoidCallback onClose;

  const _ShopCard({
    required this.shop,
    required this.onDirections,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(16),
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.secondaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.storefront, color: AppColors.onSecondaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    shop.name ?? "Unnamed shop",
                    style: AppTextStyles.titleLg(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (shop.address != null)
                    Text(
                      shop.address!,
                      style: AppTextStyles.bodyMd(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onDirections,
              icon: Icon(Icons.directions, color: AppColors.primary),
              tooltip: "Directions",
            ),
            IconButton(
              onPressed: onClose,
              icon: Icon(Icons.close, color: AppColors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final String text;

  const _InfoBanner({required this.text});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.info_outline, size: 18, color: AppColors.onSurfaceVariant),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: AppTextStyles.bodyMd())),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const _ErrorState({required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: AppColors.error, size: 40),
            const SizedBox(height: 12),
            Text(
              "Couldn't load the map",
              style: AppTextStyles.titleLg(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: AppTextStyles.bodyMd(),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onRetry, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }
}
