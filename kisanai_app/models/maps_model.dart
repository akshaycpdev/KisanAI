/// Mirrors the JSON returned by POST /maps/geocode
/// (backend/services/maps_service.py -> MapsService.geocode).
class GeocodeResult {
  final String status;
  final String? formattedAddress;
  final double? latitude;
  final double? longitude;
  final String? errorMessage;

  GeocodeResult({
    required this.status,
    this.formattedAddress,
    this.latitude,
    this.longitude,
    this.errorMessage,
  });

  bool get isOk => status == "OK";

  factory GeocodeResult.fromJson(Map<String, dynamic> json) {
    return GeocodeResult(
      status: json["status"]?.toString() ?? "ERROR",
      formattedAddress: json["formatted_address"] as String?,
      latitude: (json["latitude"] as num?)?.toDouble(),
      longitude: (json["longitude"] as num?)?.toDouble(),
      errorMessage: json["error_message"] as String?,
    );
  }
}

/// One entry in the `shops` list returned by POST /maps/nearby-shops.
class NearbyShop {
  final String? name;
  final String? address;
  final double? rating;
  final double latitude;
  final double longitude;
  final String? placeId;
  final bool? openNow;

  NearbyShop({
    this.name,
    this.address,
    this.rating,
    required this.latitude,
    required this.longitude,
    this.placeId,
    this.openNow,
  });

  factory NearbyShop.fromJson(Map<String, dynamic> json) {
    return NearbyShop(
      name: json["name"] as String?,
      address: json["address"] as String?,
      rating: (json["rating"] as num?)?.toDouble(),
      latitude: (json["latitude"] as num?)?.toDouble() ?? 0.0,
      longitude: (json["longitude"] as num?)?.toDouble() ?? 0.0,
      placeId: json["place_id"] as String?,
      openNow: json["open_now"] as bool?,
    );
  }
}

/// Full response from POST /maps/nearby-shops.
class NearbyShopsResult {
  final String status;
  final List<NearbyShop> shops;
  final String? errorMessage;

  NearbyShopsResult({
    required this.status,
    this.shops = const [],
    this.errorMessage,
  });

  factory NearbyShopsResult.fromJson(Map<String, dynamic> json) {
    return NearbyShopsResult(
      status: json["status"]?.toString() ?? "ERROR",
      shops: (json["shops"] as List<dynamic>? ?? [])
          .map((e) => NearbyShop.fromJson(e as Map<String, dynamic>))
          .toList(),
      errorMessage: json["error_message"] as String?,
    );
  }
}
