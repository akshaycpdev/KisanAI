import '../models/severity_model.dart';

class SeverityService {
  static SeverityModel getSeverity(double confidence) {
    if (confidence >= 90) {
      return SeverityModel(
        severity: "Low",
        confidence: confidence,
        recommendation:
            "Disease confidence is high. Begin treatment immediately.",
      );
    }

    if (confidence >= 70) {
      return SeverityModel(
        severity: "Moderate",
        confidence: confidence,
        recommendation:
            "Monitor the crop closely and apply recommended fungicide/pesticide.",
      );
    }

    return SeverityModel(
      severity: "High",
      confidence: confidence,
      recommendation:
          "Prediction confidence is low. Capture another image or consult an agricultural expert.",
    );
  }
}