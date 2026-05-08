import 'package:shared_preferences/shared_preferences.dart';

import 'storage_keys.dart';

/// Stores and retrieves user_id and auth token via SharedPreferences.
/// Use for login persistence; clear on logout.
class UserStorage {
  UserStorage._();

  /// Save user_id and token after login.
  static Future<void> saveUser(int userId, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(StorageKeys.userId, userId);
    await prefs.setString(StorageKeys.authToken, token);
  }

  /// Get stored user_id, or null if not set.
  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.get(StorageKeys.userId);
    if (value is int) return value;
    if (value is String) return int.tryParse(value);
    return null;
  }

  /// Get stored auth token, or null if not set.
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(StorageKeys.authToken);
  }

  /// Clear user_id and token (e.g. on logout).
  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(StorageKeys.userId);
    await prefs.remove(StorageKeys.authToken);
    await prefs.remove(StorageKeys.localProfileAvatarBase64);
  }
}
