class ProfileModel {
  final String name;
  final String phone;
  final String location;
  final String crop;
  final String farmSize;

  ProfileModel({
    required this.name,
    required this.phone,
    required this.location,
    required this.crop,
    this.farmSize = "",
  });

  factory ProfileModel.fromJson(Map<String, dynamic> json) {
    // Prefer a single "location" field (what the profile edit screen
    // actually collects). Fall back to reconstructing it from the old
    // village/district/state shape in case any data was saved before
    // this model was simplified, so existing users don't lose their
    // saved profile.
    String location = (json["location"] as String?) ?? "";
    if (location.isEmpty) {
      final parts = [json["village"], json["district"], json["state"]]
          .whereType<String>()
          .where((s) => s.isNotEmpty);
      location = parts.join(", ");
    }

    return ProfileModel(
      name: json["name"] ?? "",
      phone: json["phone"] ?? "",
      location: location,
      crop: json["crop"] ?? "",
      farmSize: json["farmSize"] ?? "",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "phone": phone,
      "location": location,
      "crop": crop,
      "farmSize": farmSize,
    };
  }
}
