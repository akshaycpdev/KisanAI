class ProfileModel {
  final String name;
  final String phone;
  final String village;
  final String district;
  final String state;
  final String crop;

  ProfileModel({
    required this.name,
    required this.phone,
    required this.village,
    required this.district,
    required this.state,
    required this.crop,
  });

  String get location => "$village, $district, $state";

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    return ProfileModel(
      name: json["name"] ?? "",
      phone: json["phone"] ?? "",
      village: json["village"] ?? "",
      district: json["district"] ?? "",
      state: json["state"] ?? "",
      crop: json["crop"] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "phone": phone,
      "village": village,
      "district": district,
      "state": state,
      "crop": crop,
    };
  }
}