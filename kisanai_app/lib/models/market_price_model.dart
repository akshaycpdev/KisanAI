/// One row from the `markets` list returned by POST /market/price.
/// Mirrors a record in backend/data/market_prices.json.
class MarketRecord {
  final String state;
  final String district;
  final String market;
  final String commodity;
  final String variety;
  final String grade;
  final String arrivalDate;
  final double minPrice;
  final double maxPrice;
  final double modalPrice;

  MarketRecord({
    required this.state,
    required this.district,
    required this.market,
    required this.commodity,
    required this.variety,
    required this.grade,
    required this.arrivalDate,
    required this.minPrice,
    required this.maxPrice,
    required this.modalPrice,
  });

  factory MarketRecord.fromJson(Map<String, dynamic> json) {
    double toDouble(dynamic v) => v == null ? 0.0 : (v as num).toDouble();
    return MarketRecord(
      state: json['state']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      market: json['market']?.toString() ?? '',
      commodity: json['commodity']?.toString() ?? '',
      variety: json['variety']?.toString() ?? '',
      grade: json['grade']?.toString() ?? '',
      arrivalDate: json['arrival_date']?.toString() ?? '',
      minPrice: toDouble(json['min_price']),
      maxPrice: toDouble(json['max_price']),
      modalPrice: toDouble(json['modal_price']),
    );
  }
}

/// Full response from POST /market/price.
class MarketPriceResult {
  final String commodity;
  final String? state;
  final double? averagePrice;
  final double? highestPrice;
  final double? lowestPrice;

  /// Today's average modal price across all markets for this commodity.
  final double? todayPrice;

  /// Lowest min_price seen across all markets this calendar month.
  final double? monthlyLowest;

  /// Highest max_price seen across all markets this calendar month.
  final double? monthlyHighest;

  final List<MarketRecord> markets;

  /// Set when the backend found no matching records.
  final String? message;

  /// True if this data came from the live Agmarknet/data.gov.in API for
  /// this request. False means the backend fell back to its cached
  /// snapshot (no API key configured, live call failed, rate-limited, etc).
  final bool live;

  MarketPriceResult({
    required this.commodity,
    this.state,
    this.averagePrice,
    this.highestPrice,
    this.lowestPrice,
    this.todayPrice,
    this.monthlyLowest,
    this.monthlyHighest,
    this.markets = const [],
    this.message,
    this.live = false,
  });

  bool get hasData => markets.isNotEmpty;

  factory MarketPriceResult.fromJson(Map<String, dynamic> json) {
    if (json.containsKey('message')) {
      return MarketPriceResult(
        commodity: '',
        message: json['message'] as String?,
        live: json['live'] as bool? ?? false,
      );
    }

    return MarketPriceResult(
      commodity: json['commodity']?.toString() ?? '',
      state: json['state'] as String?,
      averagePrice: (json['average_price'] as num?)?.toDouble(),
      highestPrice: (json['highest_price'] as num?)?.toDouble(),
      lowestPrice: (json['lowest_price'] as num?)?.toDouble(),
      todayPrice: (json['today_price'] as num?)?.toDouble(),
      monthlyLowest: (json['monthly_lowest'] as num?)?.toDouble(),
      monthlyHighest: (json['monthly_highest'] as num?)?.toDouble(),
      markets: (json['markets'] as List<dynamic>? ?? [])
          .map((e) => MarketRecord.fromJson(e as Map<String, dynamic>))
          .toList(),
      live: json['live'] as bool? ?? false,
    );
  }
}
