import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../models/user_model.dart';
import 'backend_exception.dart';

/// Thrown for expected, user-facing auth failures (duplicate email, wrong
/// password, invalid input) — as opposed to [BackendOfflineException],
/// which means the server itself couldn't be reached.
class AuthException implements Exception {
  final String message;
  const AuthException(this.message);

  @override
  String toString() => message;
}

class AuthService {
  static const String _userKey = "current_user";
  static const String _guestKey = "guest_session";

  /// Registers a new farmer account. The backend hashes the password
  /// (bcrypt) before storing it — the plaintext password is only ever
  /// sent once, over this request, and never saved on-device.
  static Future<UserModel> register({
    required String name,
    required String email,
    required String phone,
    required String password,
  }) async {
    final response = await guardedHttp(
      () => http.post(
        Uri.parse(ApiConfig.authRegisterEndpoint),
        headers: const {"Content-Type": "application/json"},
        body: jsonEncode({
          "name": name.trim(),
          "email": email.trim(),
          "phone": phone.trim(),
          "password": password,
        }),
      ),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      final user = UserModel.fromJson(jsonDecode(response.body));
      await _saveSession(user);
      return user;
    }

    throw AuthException(_extractError(response.body, "Registration failed."));
  }

  /// Logs an existing farmer in and persists the session locally so the
  /// app can skip the login screen next launch.
  static Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final response = await guardedHttp(
      () => http.post(
        Uri.parse(ApiConfig.authLoginEndpoint),
        headers: const {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email.trim(),
          "password": password,
        }),
      ),
    );

    if (response.statusCode == 200) {
      final user = UserModel.fromJson(jsonDecode(response.body));
      await _saveSession(user);
      return user;
    }

    throw AuthException(_extractError(response.body, "Invalid email or password."));
  }

  /// Requests a 6-digit reset code be emailed to [email]. The backend
  /// always returns the same generic confirmation, whether or not that
  /// email is actually registered, so this never reveals which emails
  /// have accounts.
  static Future<String> forgotPassword({required String email}) async {
    final response = await guardedHttp(
      () => http.post(
        Uri.parse(ApiConfig.authForgotPasswordEndpoint),
        headers: const {"Content-Type": "application/json"},
        body: jsonEncode({"email": email.trim()}),
      ),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data["message"] as String? ?? "If an account exists for that email, a reset code has been sent.";
    }

    throw AuthException(_extractError(response.body, "Couldn't send the reset code. Please try again."));
  }

  /// Redeems the emailed [code] to set a new password for [email].
  static Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await guardedHttp(
      () => http.post(
        Uri.parse(ApiConfig.authResetPasswordEndpoint),
        headers: const {"Content-Type": "application/json"},
        body: jsonEncode({
          "email": email.trim(),
          "code": code.trim(),
          "new_password": newPassword,
        }),
      ),
    );

    if (response.statusCode == 200) return;

    throw AuthException(_extractError(response.body, "That code is invalid or has expired."));
  }

  static Future<void> _saveSession(UserModel user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userKey, jsonEncode(user.toJson()));
    // A real login/register always supersedes a guest session.
    await prefs.remove(_guestKey);
  }

  /// Lets someone browse the app without an account. Guests never get a
  /// [UserModel] session — [getCurrentUser] stays null for them — so
  /// screens that need to tell "logged in" apart from "guest" should
  /// check [isGuest] instead.
  static Future<void> continueAsGuest() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_guestKey, true);
  }

  /// True if the current session is a guest browsing session (as opposed
  /// to a signed-in farmer, or nobody at all — e.g. right after logout).
  static Future<bool> isGuest() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_guestKey) ?? false;
  }

  /// The currently signed-in farmer, if any (persisted across app restarts).
  static Future<UserModel?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_userKey);
    if (json == null) return null;
    return UserModel.fromJson(jsonDecode(json));
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_userKey);
    await prefs.remove(_guestKey);
  }

  static String _extractError(String body, String fallback) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded["detail"] != null) {
        return decoded["detail"].toString();
      }
    } catch (_) {
      // Body wasn't JSON (e.g. a raw 500 page) — fall through.
    }
    return fallback;
  }
}
