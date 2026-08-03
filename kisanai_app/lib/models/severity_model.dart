class SeverityModel {
  final String severity;
  final double confidence;
  final String recommendation;

  SeverityModel({
    required this.severity,
    required this.confidence,
    required this.recommendation,
  });

  factory SeverityModel.fromJson(Map<String, dynamic> json) {
    return SeverityModel(
      severity: json["severity"] ?? "Unknown",
      confidence: (json["confidence"] ?? 0).toDouble(),
      recommendation: json["recommendation"] ?? "",
    );
  }
}