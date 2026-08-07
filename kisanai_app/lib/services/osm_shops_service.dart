import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

import '../models/agri_shop_model.dart';

/// Finds nearby agriculture-related shops using OpenStreetMap data via
/// the free, keyless Overpass API — no Google Maps API key required.
///
/// Covers three OSM tags:
///   shop=agrarian      -> fertilizer / seed / pesticide / equipment shops
///   shop=farm           -> farm shops selling produce/supplies directly
///   shop=garden_centre  -> nurseries / garden & plant centres
class OsmShopsService {
  OsmShopsService._();

  // Public Overpass mirrors, tried in order if one is slow/down.
  // Note: overpass.openstreetmap.ru is deliberately excluded — some
  // networks/ISPs/antivirus tools block .ru domains outright, which
  // showed up as "Connection refused" rather than a clean timeout.
  static const List<String> _mirrors = [
    "https://overpass-api.de/api/interpreter",
    "https://overpass.kumi.systems/api/interpreter",
  ];

  // Single fixed search radius, as requested: ~50km around the farmer.
  // (Previously this expanded through several radii/mirrors per search,
  // which multiplies requests and risks Overpass rate-limiting on a
  // free public mirror — a single 50km query is simpler and predictable.)
  static const List<int> _radiiMeters = [50000];

  /// Fetches nearby agriculture shops around [latitude]/[longitude],
  /// expanding the search radius until at least [minResults] are found
  /// (or the radius caps out). Results are sorted nearest-first.
  static Future<List<AgriShop>> findNearby({
    required double latitude,
    required double longitude,
    int minResults = 30,
  }) async {
    List<AgriShop> best = [];
    Object? lastError;

    for (final radius in _radiiMeters) {
      try {
        final shops = await _queryOverpass(
          latitude: latitude,
          longitude: longitude,
          radiusM: radius,
        );
        if (shops.length > best.length) best = shops;
        if (best.length >= minResults) break;
      } catch (e) {
        // Keep trying the next radius (if any), but remember the error —
        // if every radius fails, we surface it instead of silently
        // reporting "0 shops found" for what was actually a network failure.
        lastError = e;
        continue;
      }
    }

    // Only throw if we have NO results AND every attempt genuinely failed.
    // An empty list from a successful query (real "no shops nearby") is
    // left alone and returned as-is.
    if (best.isEmpty && lastError != null) {
      throw lastError is Exception ? lastError : Exception(lastError.toString());
    }

    best.sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    return best;
  }

  static Future<List<AgriShop>> _queryOverpass({
    required double latitude,
    required double longitude,
    required int radiusM,
  }) async {
    final query = """
[out:json][timeout:40];
(
  node["shop"="agrarian"](around:$radiusM,$latitude,$longitude);
  way["shop"="agrarian"](around:$radiusM,$latitude,$longitude);
  node["shop"="farm"](around:$radiusM,$latitude,$longitude);
  way["shop"="farm"](around:$radiusM,$latitude,$longitude);
  node["shop"="garden_centre"](around:$radiusM,$latitude,$longitude);
  way["shop"="garden_centre"](around:$radiusM,$latitude,$longitude);
);
out center tags;
""";

    Exception? lastError;

    for (final mirror in _mirrors) {
      try {
        final response = await http
            .post(
              Uri.parse(mirror),
              body: {"data": query},
            )
            .timeout(const Duration(seconds: 40));

        if (response.statusCode == 429) {
          // Rate-limited by this mirror's free public instance. Give it a
          // moment before trying the next mirror instead of hammering
          // straight through — hitting the next one immediately often
          // just trips the same limit again.
          lastError = Exception(
            "OpenStreetMap's free map service is temporarily busy (too many requests). Please wait a minute and try again.",
          );
          await Future.delayed(const Duration(seconds: 3));
          continue;
        }

        if (response.statusCode != 200) {
          lastError = Exception("Overpass returned ${response.statusCode}");
          continue;
        }

        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        final elements = (decoded["elements"] as List<dynamic>? ?? []);

        final shops = <AgriShop>[];
        for (final el in elements) {
          final map = el as Map<String, dynamic>;
          final tags = (map["tags"] as Map<String, dynamic>?) ?? {};

          double? lat = (map["lat"] as num?)?.toDouble();
          double? lon = (map["lon"] as num?)?.toDouble();
          if (lat == null || lon == null) {
            final center = map["center"] as Map<String, dynamic>?;
            lat = (center?["lat"] as num?)?.toDouble();
            lon = (center?["lon"] as num?)?.toDouble();
          }
          if (lat == null || lon == null) continue;

          final shopTag = tags["shop"]?.toString();
          final category = switch (shopTag) {
            "agrarian" => "Agri Supplies",
            "farm" => "Farm Shop",
            "garden_centre" => "Garden Centre",
            _ => "Agriculture Shop",
          };

          final name = tags["name"]?.toString() ??
              tags["brand"]?.toString() ??
              tags["operator"]?.toString() ??
              category;

          final addressParts = [
            tags["addr:housenumber"],
            tags["addr:street"],
            tags["addr:city"],
          ].where((p) => p != null && p.toString().trim().isNotEmpty).join(", ");

          final distance = Geolocator.distanceBetween(
            latitude,
            longitude,
            lat,
            lon,
          );

          shops.add(AgriShop(
            id: "${map["type"]}/${map["id"]}",
            name: name,
            category: category,
            latitude: lat,
            longitude: lon,
            distanceMeters: distance,
            address: addressParts.isEmpty ? null : addressParts,
            phone: tags["phone"]?.toString() ?? tags["contact:phone"]?.toString(),
            openingHours: tags["opening_hours"]?.toString(),
          ));
        }

        return shops;
      } catch (e) {
        lastError = e is Exception ? e : Exception(e.toString());
        continue; // try next mirror
      }
    }

    throw lastError ?? Exception("Could not reach any Overpass mirror.");
  }
}
