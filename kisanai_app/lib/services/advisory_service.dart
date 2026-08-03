import '../models/advisory_model.dart';

class AdvisoryService {
  static AdvisoryModel getAdvice(String disease) {
    switch (disease.toLowerCase()) {

      case "early blight":
        return AdvisoryModel(
          irrigation: "Water only in the morning.",
          fertilizer: "Use NPK 19:19:19 once every two weeks.",
          diseaseControl:
              "Spray Mancozeb fungicide every 7 days.",
          nextInspection: "Inspect again after 5 days.",
          farmerTip:
              "Remove infected leaves immediately.",
        );

      case "late blight":
        return AdvisoryModel(
          irrigation: "Avoid overhead watering.",
          fertilizer: "Use potassium-rich fertilizer.",
          diseaseControl:
              "Apply Copper Oxychloride spray.",
          nextInspection: "Inspect after 3 days.",
          farmerTip:
              "Increase spacing for better airflow.",
        );

      default:
        return AdvisoryModel(
          irrigation:
              "Maintain regular irrigation schedule.",
          fertilizer:
              "Use balanced fertilizer.",
          diseaseControl:
              "Monitor crop regularly.",
          nextInspection:
              "Inspect again after one week.",
          farmerTip:
              "Keep the field clean and weed-free.",
        );
    }
  }
}