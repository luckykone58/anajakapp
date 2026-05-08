import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/config/app_config.dart';
import '../../core/helpers/result.dart';

/// Tokens and claims for backend [AuthService.loginWithGoogle].
class GoogleSignInCredentials {
  const GoogleSignInCredentials({
    required this.email,
    required this.idToken,
    required this.accessToken,
    required this.emailVerified,
  });

  final String email;
  final String idToken;

  /// OAuth access token (may be empty if Google did not return one for the granted scopes).
  final String accessToken;

  /// From ID token `email_verified` claim when present; otherwise false.
  final bool emailVerified;
}

/// Google Sign-In for Android and iOS: silent sign-in when possible, interactive otherwise.
///
/// Android: [AppConfig.googleServerClientId] and/or `default_web_client_id` in
/// `android/app/src/main/res/values/strings.xml` (no Firebase required).
/// iOS: set [AppConfig.googleIosClientId] to your **iOS** OAuth client ID, or leave empty
/// to fall back to [googleServerClientId]. Add reversed client URL scheme in `Info.plist`.
class GoogleAuthService {
  GoogleAuthService({GoogleSignIn? googleSignIn})
      : _google = googleSignIn ?? _createDefaultGoogleSignIn();

  final GoogleSignIn _google;

  static GoogleSignIn _createDefaultGoogleSignIn() {
    final server = AppConfig.googleServerClientId.trim();
    final serverClientId = server.isEmpty ? null : server;

    String? iosClientId;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = AppConfig.googleIosClientId.trim();
      iosClientId = ios.isEmpty ? serverClientId : ios;
    }

    return GoogleSignIn(
      scopes: const <String>[
        'email',
        'openid',
        'profile',
      ],
      clientId: iosClientId,
      serverClientId: serverClientId,
    );
  }

  static String _messageForPlatformException(PlatformException e) {
    final platformCode = e.code.toLowerCase();
    final m = (e.message ?? '').toLowerCase();

    final isSignInFailed =
        platformCode == 'sign_in_failed' || platformCode == 'signed_in_failed';

    if (isSignInFailed) {
      if (m.contains('apiexception: 10') ||
          m.contains('statuscode=10') ||
          RegExp(r'\b10:\s').hasMatch(m)) {
        return 'Google Sign-In setup error: add this app’s SHA-1 fingerprints and '
            'matching package name to the Android OAuth client in Google Cloud, '
            'and use the Web client ID for ID tokens (same project).';
      }
      if (m.contains('apiexception: 7') || m.contains('network_error')) {
        return 'Network error during Google Sign-In. Check your connection.';
      }
      if (m.contains('apiexception: 8')) {
        return 'Google Play Services issue. Update Google Play Services and try again.';
      }
      return 'Google Sign-In failed. Check Cloud Console (Android client, SHA-1, Web client ID).';
    }

    final parts = <String>[
      if (e.code.isNotEmpty) e.code,
      if (e.message != null && e.message!.isNotEmpty) e.message!,
    ];
    return parts.isEmpty
        ? 'Google Sign-In failed (platform)'
        : parts.join(': ');
  }

  static bool _emailVerifiedFromIdToken(String idToken) {
    final parts = idToken.split('.');
    if (parts.length != 3) return false;
    try {
      var payload = parts[1];
      switch (payload.length % 4) {
        case 2:
          payload += '==';
          break;
        case 3:
          payload += '=';
          break;
      }
      final json =
          jsonDecode(utf8.decode(base64Url.decode(payload)))
              as Map<String, dynamic>;
      final v = json['email_verified'];
      if (v is bool) return v;
      if (v is String) return v.toLowerCase() == 'true';
      return false;
    } catch (_) {
      return false;
    }
  }

  static Future<GoogleSignInCredentials?> _credentialsFromAccount(
    GoogleSignInAccount account,
  ) async {
    final auth = await account.authentication;
    final id = auth.idToken ?? '';
    if (id.isEmpty) {
      return null;
    }

    final email = account.email.trim();
    if (email.isEmpty) {
      return null;
    }

    final access = auth.accessToken ?? '';
    return GoogleSignInCredentials(
      email: email,
      idToken: id,
      accessToken: access,
      emailVerified: _emailVerifiedFromIdToken(id),
    );
  }

  /// Restore session without UI when Google already has a valid session for this app.
  Future<Result<GoogleSignInCredentials>> signInSilently() async {
    try {
      final account = await _google.signInSilently(suppressErrors: false);
      if (account == null) {
        return const Failure('Sign in required');
      }
      final cred = await _credentialsFromAccount(account);
      if (cred == null) {
        return const Failure(
          'No ID token from Google. Set Web client ID (server client) in AppConfig '
          'and default_web_client_id on Android; iOS needs client ID + URL scheme.',
        );
      }
      return Success(cred);
    } on PlatformException catch (e) {
      if (e.code == GoogleSignIn.kSignInRequiredError) {
        return const Failure('Sign in required');
      }
      return Failure(_messageForPlatformException(e));
    } catch (e) {
      return Failure(e.toString());
    }
  }

  /// Tries [signInSilently] without throwing, then [GoogleSignIn.signIn] if needed.
  /// Prefer this for “Continue with Google” to avoid an extra account sheet when already signed in.
  Future<Result<GoogleSignInCredentials>> signIn() async {
    try {
      GoogleSignInAccount? account =
          await _google.signInSilently(suppressErrors: true);

      account ??= await _google.signIn();
      if (account == null) {
        return const Failure('Sign in cancelled');
      }

      final cred = await _credentialsFromAccount(account);
      if (cred == null) {
        return const Failure(
          'No ID token from Google. Set Web client ID (server client) in AppConfig '
          'and default_web_client_id on Android; iOS needs client ID + URL scheme.',
        );
      }
      return Success(cred);
    } on PlatformException catch (e) {
      return Failure(_messageForPlatformException(e));
    } catch (e) {
      return Failure(e.toString());
    }
  }

  /// Clears the Google session locally so the next sign-in can show the account picker
  /// and obtain fresh tokens (use after backend logout).
  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {}
  }

  /// Revokes access (stronger than [signOut]); use only when you need full disconnect.
  Future<void> disconnect() async {
    try {
      await _google.disconnect();
    } catch (_) {}
  }
}
