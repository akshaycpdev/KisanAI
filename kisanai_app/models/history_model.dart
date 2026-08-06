class HistoryModel {
  final String crop;
  final String disease;
  final double confidence;
  final String imagePath;
  final String date;

  HistoryModel({
    required this.crop,
    required this.disease,
    required this.confidence,
    required this.imagePath,
    required this.date,
  });

  Map<String, dynamic> toJson() {
    return {
      "crop": crop,
      "disease": disease,
      "confidence": confidence,
      "imagePath": imagePath,
      "date": date,
    };
  }

  factory HistoryModel.fromJson(Map<String, dynamic> json) {
    return HistoryModel(
      crop: json["crop"],
      disease: json["disease"],
      confidence: json["confidence"].toDouble(),
      imagePath: json["imagePath"],
      date: json["date"],
    );
  }
}