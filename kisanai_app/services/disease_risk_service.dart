import '../models/disease_risk_model.dart';

class DiseaseRiskService {
  static DiseaseRiskModel calculate({
    required double temperature,
    required int humidity,
  }) {
    // High Risk
    if (humidity >= 80 && temperature >= 24 && temperature <= 32) {
      return DiseaseRiskModel(
        level: "🔴 HIGH",
        message:
            "Current weather is highly favorable for rapid disease spread. Inspect crops daily and apply preventive fungicides if necessary.",
      );
    }

    // Medium Risk
    if (humidity >= 60) {
      return DiseaseRiskModel(
        level: "🟡 MEDIUM",
        message:
            "Weather conditions may promote disease development. Continue monitoring your field regularly.",
      );
    }

    // Low Risk
    return DiseaseRiskModel(
      level: "🟢 LOW",
      message:
          "Current weather conditions are not favorable for major disease outbreaks.",
    );
  }
}