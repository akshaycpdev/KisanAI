import 'package:shared_preferences/shared_preferences.dart';

/// Persists the farmer's chosen app language (stored as an ISO code, e.g.
/// "en", "hi", "ta"). Defaults to English when nothing has been picked yet.
class LanguageService {
  LanguageService._();

  static const String _key = 'app_language_code';
  static const String defaultCode = 'en';

  static Future<void> saveLanguageCode(String code) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, code);
  }

  static Future<String> getLanguageCode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) ?? defaultCode;
  }
}
