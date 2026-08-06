/// Mirrors the JSON returned by POST /fertilizer/recommend
/// (backend/services/fertilizer_service.py, backed by data/fertilizers.json).
class FertilizerRecommendationModel {
  final String? crop;
  final String? disease;
  final String? soil;
  final String? fertilizer;
  final String? dose;
  final String? frequency;
  final String? organic;
  final String? reason;

  /// Set when the backend found no matching record for the given
  /// crop/disease/soil combination.
  final String? message;

  FertilizerRecommendationModel({
    this.crop,
    this.disease,
    this.soil,
    this.fertilizer,
    this.dose,
    this.frequency,
    this.organic,
    this.reason,
    this.message,
  });

  bool get hasRecommendation => fertilizer != null;

  factory FertilizerRecommendationModel.fromJson(Map<String, dynamic> json) {
    return FertilizerRecommendationModel(
      crop: json['crop'] as String?,
      disease: json['disease'] as String?,
      soil: json['soil'] as String?,
      fertilizer: json['fertilizer'] as String?,
      dose: json['dose'] as String?,
      frequency: json['frequency'] as String?,
      organic: json['organic'] as String?,
      reason: json['reason'] as String?,
      message: json['message'] as String?,
    );
  }
}
