import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/farmer_model.dart';

class FarmerService {
  static const String key = "farmer_profile";

  static Future<void> save(FarmerModel farmer) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      key,
      jsonEncode(farmer.toJson()),
    );
  }

  static Future<FarmerModel?> getFarmer() async {
    final prefs = await SharedPreferences.getInstance();

    final json = prefs.getString(key);

    if (json == null) return null;

    return FarmerModel.fromJson(
      jsonDecode(json),
    );
  }
}