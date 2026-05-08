import 'package:flutter/foundation.dart';

/// Global app configuration. API base URL and feature flags live here.
class AppConfig {
  AppConfig._();

  /// Verbose API logging (full response bodies). True only in debug/profile builds.
  static bool get debug => kDebugMode;

  /// Log API URL, status code, and errors to Android logcat / Xcode console in **release** too.
  /// Filter logcat: `adb logcat -s flutter AnajakAPI`
  /// Set to false after you confirm release networking works.
  static const bool logApiInRelease = true;

  /// Base URL for all API calls (auth, movies, sliders, etc.).
  /// WordPress mobile API: https://www.anajakhd.com/wp-json/mobile/v1
  /// Do not use localhost here for real devices — use your public HTTPS host.
  static const String apiBaseUrl = 'https://www.anajakhd.com/wp-json/mobile/v1';

  /// Alias for apiBaseUrl so existing mobile-only services keep working.
  static const String mobileApiBaseUrl = apiBaseUrl;

  /// Timeout for API requests in seconds (general [ApiClient]).
  static const int apiTimeoutSeconds = 30;

  /// Web application OAuth 2.0 client ID (Google Cloud Console).
  /// Used as [GoogleSignIn.serverClientId] for ID tokens and should match
  /// Android `default_web_client_id` in `strings.xml` (no Firebase required).
  static const String googleServerClientId =
      '52533278488-2si29128vq2hh59evts92gtbu0mks7pr.apps.googleusercontent.com';

  /// iOS OAuth **client ID** (type *iOS* in Google Cloud). If empty, [googleServerClientId]
  /// is used as `clientId` on iOS (only valid if your iOS OAuth client matches).
  static const String googleIosClientId = '';

  /// Per-attempt timeout for home sliders (retries use this each time).
  static const int homeSlidersTimeoutSeconds = 18;

  /// GET getHomeSliders retry count (total attempts = this value).
  static const int homeSlidersMaxAttempts = 3;
}
