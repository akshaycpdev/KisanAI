import '../models/crop_recommendation_model.dart';

class CropRecommendationService {
  static List<CropRecommendationModel> recommend(
    double temperature,
    int humidity,
  ) {
    List<CropRecommendationModel> crops = [];

    if (temperature > 30) {
      crops.add(
        CropRecommendationModel(
          crop: "Millet",
          reason: "High temperature tolerant crop.",
        ),
      );

      crops.add(
        CropRecommendationModel(
          crop: "Groundnut",
          reason: "Performs well in warm climates.",
        ),
      );
    }

    if (temperature >= 24 && temperature <= 30) {
      crops.add(
        CropRecommendationModel(
          crop: "Rice",
          reason: "Suitable temperature for rice cultivation.",
        ),
      );

      crops.add(
        CropRecommendationModel(
          crop: "Maize",
          reason: "Ideal weather for maize growth.",
        ),
      );
    }

    if (temperature < 24) {
      crops.add(
        CropRecommendationModel(
          crop: "Potato",
          reason: "Cool weather crop.",
        ),
      );

      crops.add(
        CropRecommendationModel(
          crop: "Wheat",
          reason: "Thrives in lower temperatures.",
        ),
      );
    }

    if (humidity > 70) {
      crops.add(
        CropRecommendationModel(
          crop: "Sugarcane",
          reason: "High humidity supports growth.",
        ),
      );
    }

    return crops;
  }
}