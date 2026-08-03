import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/history_model.dart';

class HistoryService {
  static const String historyKey = "prediction_history";

  /// Save one prediction
  static Future<void> savePrediction(HistoryModel prediction) async {
    final prefs = await SharedPreferences.getInstance();

    final history = await getHistory();

    history.insert(0, prediction);

    await saveHistory(history);
  }

  /// Save complete history list
  static Future<void> saveHistory(List<HistoryModel> history) async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> jsonList = history
        .map((item) => jsonEncode(item.toJson()))
        .toList();

    await prefs.setStringList(historyKey, jsonList);
  }

  /// Load history
  static Future<List<HistoryModel>> getHistory() async {
    final prefs = await SharedPreferences.getInstance();

    final List<String> jsonList =
        prefs.getStringList(historyKey) ?? [];

    return jsonList
        .map(
          (item) => HistoryModel.fromJson(
            jsonDecode(item),
          ),
        )
        .toList();
  }

  /// Clear all history
  static Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(historyKey);
  }
}