class AdvisoryModel {
  final String title;
  final String message;
  final String recommendation;
  final String? irrigation;
  final String? fertilizer;
  final String? pestControl;
  final String? diseaseControl;
  final String? nextInspection;
  final String? farmerTip;
  final String? id;
  final String? crop;
  final String? cropStage;
  final String? priority;
  final String? category;
  final String? weatherSummary;
  final DateTime? date;

  AdvisoryModel({
    this.title = '',
    this.message = '',
    this.recommendation = '',
    this.irrigation,
    this.fertilizer,
    this.pestControl,
    this.diseaseControl,
    this.nextInspection,
    this.farmerTip,
    this.id,
    this.crop,
    this.cropStage,
    this.priority,
    this.category,
    this.weatherSummary,
    this.date,
  });

  factory AdvisoryModel.fromJson(Map<String, dynamic> json) {
    return AdvisoryModel(
      title: json['title'] ?? '',
      message: json['message'] ?? json['description'] ?? '',
      recommendation: json['recommendation'] ?? json['action'] ?? '',
      irrigation: json['irrigation'],
      fertilizer: json['fertilizer'],
      pestControl: json['pestControl'] ?? json['pest_control'],
      diseaseControl: json['diseaseControl'] ?? json['disease_control'],
      nextInspection: json['nextInspection'] ?? json['next_inspection'],
      farmerTip: json['farmerTip'] ?? json['farmer_tip'],
      id: json['id']?.toString(),
      crop: json['crop'],
      cropStage: json['cropStage'] ?? json['crop_stage'],
      priority: json['priority'] ?? json['urgency'],
      category: json['category'],
      weatherSummary: json['weatherSummary'] ?? json['weather_summary'],
      date: json['date'] != null ? DateTime.tryParse(json['date'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'message': message,
      'recommendation': recommendation,
      'irrigation': irrigation,
      'fertilizer': fertilizer,
      'pestControl': pestControl,
      'diseaseControl': diseaseControl,
      'nextInspection': nextInspection,
      'farmerTip': farmerTip,
      'id': id,
      'crop': crop,
      'cropStage': cropStage,
      'priority': priority,
      'category': category,
      'weatherSummary': weatherSummary,
      'date': date?.toIso8601String(),
    };
  }
}