/// A single agriculture-related shop found via the OpenStreetMap
/// Overpass API (shop=agrarian / shop=farm / shop=garden_centre).
class AgriShop {
  final String id;
  final String name;
  final String category; // "Agri Supplies" | "Farm Shop" | "Garden Centre"
  final double latitude;
  final double longitude;
  final String? address;
  final String? phone;
  final String? openingHours;

  /// Straight-line distance from the user, in meters. Filled in after
  /// fetching, once we know the user's own location.
  final double distanceMeters;

  AgriShop({
    required this.id,
    required this.name,
    required this.category,
    required this.latitude,
    required this.longitude,
    required this.distanceMeters,
    this.address,
    this.phone,
    this.openingHours,
  });

  String get distanceLabel {
    if (distanceMeters < 1000) {
      return "${distanceMeters.round()} m";
    }
    return "${(distanceMeters / 1000).toStringAsFixed(1)} km";
  }
}
