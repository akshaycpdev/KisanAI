import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/profile_model.dart';

class ProfileService {
  static const String _key = "farmer_profile";

  static Future<void> saveProfile(ProfileModel profile) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _key,
      jsonEncode(profile.toJson()),
    );
  }

  static Future<ProfileModel> getProfile() async {
    final prefs = await SharedPreferences.getInstance();

    final data = prefs.getString(_key);

    if (data == null) {
      return ProfileModel(
        name: "",
        phone: "",
        village: "",
        district: "",
        state: "",
        crop: "",
      );
    }

    return ProfileModel.fromJson(jsonDecode(data));
  }
}