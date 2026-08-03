class FarmerModel {
  final String name;
  final String phone;
  final String location;
  final String crop;

  FarmerModel({
    required this.name,
    required this.phone,
    required this.location,
    required this.crop,
  });

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "phone": phone,
      "location": location,
      "crop": crop,
    };
  }

  factory FarmerModel.fromJson(Map<String, dynamic> json) {
    return FarmerModel(
      name: json["name"] ?? "",
      phone: json["phone"] ?? "",
      location: json["location"] ?? "",
      crop: json["crop"] ?? "",
    );
  }
}