/// A field boundary registered with Agromonitoring, as returned by
/// GET /satellite/polygons and POST /satellite/polygons.
/// (backend/services/satellite_service.py proxies the Agromonitoring API
/// response as-is, so this mirrors their polygon object shape.)
class SatellitePolygon {
  final String id;
  final String name;
  final double? areaHectares;
  final List<double>? center; // [lon, lat]

  SatellitePolygon({
    required this.id,
    required this.name,
    this.areaHectares,
    this.center,
  });

  factory SatellitePolygon.fromJson(Map<String, dynamic> json) {
    return SatellitePolygon(
      id: json["id"]?.toString() ?? "",
      name: json["name"]?.toString() ?? "Unnamed field",
      areaHectares: (json["area"] as num?)?.toDouble(),
      center: (json["center"] as List<dynamic>?)
          ?.map((e) => (e as num).toDouble())
          .toList(),
    );
  }
}

/// One entry in the `images` list returned by POST /satellite/imagery.
class SatelliteImage {
  final int? date; // unix timestamp
  final double? cloudCoverPct;
  final String? trueColorUrl;
  final String? falseColorUrl;
  final String? ndviUrl;
  final String? statsUrl;

  SatelliteImage({
    this.date,
    this.cloudCoverPct,
    this.trueColorUrl,
    this.falseColorUrl,
    this.ndviUrl,
    this.statsUrl,
  });

  DateTime? get dateTime =>
      date != null ? DateTime.fromMillisecondsSinceEpoch(date! * 1000) : null;

  factory SatelliteImage.fromJson(Map<String, dynamic> json) {
    return SatelliteImage(
      date: (json["date"] as num?)?.toInt(),
      cloudCoverPct: (json["cloud_cover_pct"] as num?)?.toDouble(),
      trueColorUrl: json["true_color_url"] as String?,
      falseColorUrl: json["false_color_url"] as String?,
      ndviUrl: json["ndvi_url"] as String?,
      statsUrl: json["stats_url"] as String?,
    );
  }
}

/// Full response from POST /satellite/imagery.
class SatelliteImagerySearchResult {
  final String status;
  final List<SatelliteImage> images;

  SatelliteImagerySearchResult({
    required this.status,
    this.images = const [],
  });

  /// Most recent image (the backend/Agromonitoring returns results
  /// ordered oldest -> newest).
  SatelliteImage? get latest => images.isNotEmpty ? images.last : null;

  factory SatelliteImagerySearchResult.fromJson(Map<String, dynamic> json) {
    return SatelliteImagerySearchResult(
      status: json["status"]?.toString() ?? "ERROR",
      images: (json["images"] as List<dynamic>? ?? [])
          .map((e) => SatelliteImage.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
