import 'dart:convert';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/market_price_model.dart';
import 'backend_exception.dart';

/// Talks to POST /market/price on the KISANAI backend.
class MarketService {
  static Future<MarketPriceResult> getPrices({
    required String commodity,
    String? state,
    String? district,
    String? market,
  }) async {
    final response = await guardedHttp(() => http.post(
      Uri.parse(ApiConfig.marketPriceEndpoint),
      headers: {"Content-Type": "application/json"},
      body: jsonEncode({
        "commodity": commodity,
        "state": state,
        "district": district,
        "market": market,
      }),
    ));

    if (response.statusCode == 200) {
      return MarketPriceResult.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>,
      );
    }

    throw Exception("Failed to fetch market prices: ${response.body}");
  }
}
