import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/agri_shop_model.dart';
import '../../services/location_service.dart';
import '../../services/osm_shops_service.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_text_styles.dart';

class NearbyShopsMapScreen extends StatefulWidget {
  const NearbyShopsMapScreen({super.key});

  @override
  State<NearbyShopsMapScreen> createState() => _NearbyShopsMapScreenState();
}

enum _LoadState { loading, locationDenied, error, ready }

class _NearbyShopsMapScreenState extends State<NearbyShopsMapScreen> {
  final MapController mapController = MapController();

  _LoadState state = _LoadState.loading;
  String? errorMessage;

  LatLng? userLocation;
  List<AgriShop> shops = [];
  AgriShop? selectedShop;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      state = _LoadState.loading;
      errorMessage = null;
    });

    final position = await LocationService.getLocation();
    if (!mounted) return;
    if (position == null) {
      setState(() => state = _LoadState.locationDenied);
      return;
    }

    final me = LatLng(position.latitude, position.longitude);

    try {
      final found = await OsmShopsService.findNearby(
        latitude: position.latitude,
        longitude: position.longitude,
        minResults: 30,
      );
      if (!mounted) return;
      setState(() {
        userLocation = me;
        shops = found;
        state = _LoadState.ready;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString().replaceFirst('Exception: ', '');
        state = _LoadState.error;
      });
    }
  }

  void _focusShop(AgriShop shop) {
    setState(() => selectedShop = shop);
    mapController.move(LatLng(shop.latitude, shop.longitude), 16);
  }

  Future<void> _openDirections(AgriShop shop) async {
    // geo: URI lets the OS offer whatever maps app is installed
    // (OSM-based apps, Google Maps, etc). Falls back to Google Maps
    // web directions if nothing handles it.
    final geoUri = Uri.parse(
      "geo:${shop.latitude},${shop.longitude}?q=${shop.latitude},${shop.longitude}(${Uri.encodeComponent(shop.name)})",
    );
    if (await canLaunchUrl(geoUri)) {
      await launchUrl(geoUri);
      return;
    }
    final webUri = Uri.parse(
      "https://www.google.com/maps/dir/?api=1&destination=${shop.latitude},${shop.longitude}",
    );
    await launchUrl(webUri, mode: LaunchMode.externalApplication);
  }

  Future<void> _call(AgriShop shop) async {
    if (shop.phone == null) return;
    final uri = Uri.parse("tel:${shop.phone}");
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Stack(
          children: [
            _buildBody(),
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: _TopBar(
                shopCount: shops.length,
                onBack: () => Navigator.pop(context),
                onRefresh: _load,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    switch (state) {
      case _LoadState.loading:
        return const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: AppColors.primary),
              SizedBox(height: 12),
              Text("Finding nearby agriculture shops…"),
            ],
          ),
        );

      case _LoadState.locationDenied:
        return _MessageState(
          icon: Icons.location_off,
          title: "Location access needed",
          message:
              "KISANAI needs your location to find agriculture shops near you. Please allow location access in Settings and try again.",
          actionLabel: "Try again",
          onAction: _load,
        );

      case _LoadState.error:
        return _MessageState(
          icon: Icons.wifi_off,
          title: "Couldn't load shops",
          message: errorMessage ?? "Something went wrong reaching OpenStreetMap.",
          actionLabel: "Retry",
          onAction: _load,
        );

      case _LoadState.ready:
        return _buildMap();
    }
  }

  Widget _buildMap() {
    final me = userLocation!;
    return Stack(
      children: [
        FlutterMap(
          mapController: mapController,
          options: MapOptions(
            initialCenter: me,
            initialZoom: 9,
            minZoom: 3,
            maxZoom: 18,
          ),
          children: [
            TileLayer(
              urlTemplate: "https://tile.openstreetmap.org/{z}/{x}/{y}.png",
              userAgentPackageName: "com.kisanai.agriai_app",
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: me,
                  width: 40,
                  height: 40,
                  child: const _UserPin(),
                ),
                for (final shop in shops)
                  Marker(
                    point: LatLng(shop.latitude, shop.longitude),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _focusShop(shop),
                      child: _ShopPin(highlighted: selectedShop?.id == shop.id),
                    ),
                  ),
              ],
            ),
            const RichAttributionWidget(
              attributions: [
                TextSourceAttribution("OpenStreetMap contributors"),
              ],
            ),
          ],
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.28,
          minChildSize: 0.14,
          maxChildSize: 0.75,
          builder: (context, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: AppColors.surfaceContainerLowest,
                borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 12)],
              ),
              child: Column(
                children: [
                  const SizedBox(height: 8),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "${shops.length} agriculture shops nearby",
                        style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      itemCount: shops.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final shop = shops[index];
                        return _ShopListTile(
                          shop: shop,
                          selected: selectedShop?.id == shop.id,
                          onTap: () => _focusShop(shop),
                          onDirections: () => _openDirections(shop),
                          onCall: shop.phone != null ? () => _call(shop) : null,
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}

class _TopBar extends StatelessWidget {
  final int shopCount;
  final VoidCallback onBack;
  final VoidCallback onRefresh;

  const _TopBar({required this.shopCount, required this.onBack, required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 8)],
      ),
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.arrow_back), onPressed: onBack),
          Expanded(
            child: Text(
              "Nearby Agriculture Shops",
              style: AppTextStyles.labelLg().copyWith(fontWeight: FontWeight.w600),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: onRefresh),
        ],
      ),
    );
  }
}

class _UserPin extends StatelessWidget {
  const _UserPin();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [BoxShadow(color: Colors.black38, blurRadius: 6)],
      ),
      child: const Icon(Icons.person, color: Colors.white, size: 18),
    );
  }
}

class _ShopPin extends StatelessWidget {
  final bool highlighted;
  const _ShopPin({required this.highlighted});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.storefront,
      color: highlighted ? AppColors.error : Colors.orange.shade800,
      size: highlighted ? 38 : 30,
      shadows: const [Shadow(color: Colors.black38, blurRadius: 4)],
    );
  }
}

class _ShopListTile extends StatelessWidget {
  final AgriShop shop;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onDirections;
  final VoidCallback? onCall;

  const _ShopListTile({
    required this.shop,
    required this.selected,
    required this.onTap,
    required this.onDirections,
    this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      tileColor: selected ? AppColors.primaryContainer.withValues(alpha: 0.08) : null,
      leading: CircleAvatar(
        backgroundColor: AppColors.primaryContainer,
        child: const Icon(Icons.storefront, color: AppColors.onPrimary, size: 18),
      ),
      title: Text(shop.name, style: AppTextStyles.bodyLg().copyWith(fontWeight: FontWeight.w600)),
      subtitle: Text(
        [shop.category, if (shop.address != null) shop.address!].join(" · "),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: AppTextStyles.bodyMd(color: AppColors.onSurfaceVariant),
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(shop.distanceLabel, style: AppTextStyles.labelMd(color: AppColors.primary)),
          const SizedBox(height: 6),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (onCall != null)
                IconButton(
                  icon: const Icon(Icons.call, size: 18, color: AppColors.primary),
                  onPressed: onCall,
                  tooltip: "Call",
                  visualDensity: VisualDensity.compact,
                ),
              IconButton(
                icon: const Icon(Icons.directions, size: 18, color: AppColors.primary),
                onPressed: onDirections,
                tooltip: "Directions",
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
        ],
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
            const SizedBox(height: 16),
            Text(title, style: AppTextStyles.titleLg(), textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(message, style: AppTextStyles.bodyMd(), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: onAction,
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary, foregroundColor: Colors.white),
              child: Text(actionLabel),
            ),
          ],
        ),
      ),
    );
  }
}
