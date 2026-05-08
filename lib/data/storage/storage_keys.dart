/// Keys for local storage. Single place to avoid typos and magic strings.
class StorageKeys {
  StorageKeys._();

  static const String authToken = 'auth_token';
  static const String isLoggedIn = 'is_logged_in';
  static const String userId = 'user_id';
  static const String userJson = 'user_json';

  /// User setting: allow notifications. 0 = off, 1 = on. Default 0.
  static const String allowNotifications = 'allow_notifications';

  /// Cached JSON array from getHomeSliders (fallback when network fails).
  static const String homeSlidersCacheJson = 'home_sliders_cache_json_v1';

  /// Local-only profile avatar (base64 JPEG), device only — not synced to API.
  static const String localProfileAvatarBase64 = 'local_profile_avatar_base64_v1';
}
