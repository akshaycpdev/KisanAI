import 'package:shared_preferences/shared_preferences.dart';

/// Persists whether the farmer wants push notifications
/// (weather alerts, disease risk warnings, scheme updates, etc.) from KISANAI.
class NotificationSettingsService {
  NotificationSettingsService._();

  static const String _key = 'notifications_enabled';

  static Future<void> setEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, enabled);
  }

  static Future<bool> getEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    // Notifications are on by default so farmers don't miss alerts.
    return prefs.getBool(_key) ?? true;
  }
}
