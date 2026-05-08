import 'dart:convert';

import '../../core/helpers/result.dart';
import '../models/user_model.dart';
import '../storage/local_storage.dart';
import '../storage/storage_keys.dart';
import '../storage/user_storage.dart';
import 'api_client.dart';

class AuthService {
  AuthService(
    this._api,
    this._storage, {
    Future<void> Function()? clearGoogleSession,
  }) : _clearGoogleSession = clearGoogleSession;

  final ApiClient _api;
  final LocalStorage _storage;
  final Future<void> Function()? _clearGoogleSession;

  /// Login user (legacy email). Prefer [loginUser] for username/password API.
  Future<Result<UserModel>> login(String email, String password) async {
    final result = await _api.post('auth/login', body: {
      'email': email,
      'password': password,
    });
    return await matchResult(result);
  }

  /// Login via userLogin endpoint: username, password.
  /// Response: success 0 = error (message), success 1 = user_id & token, save to UserStorage and go home.
  Future<Result<String>> loginUser({
    required String username,
    required String password,
  }) async {
    final result = await _api.post('userLogin', body: {
      'username': username.trim(),
      'password': password,
    });

    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }

    final data = (result as Success).data;
    final success = data['success'];
    final message = data['message'] as String? ?? '';

    if (success != 1) {
      return Failure(
          message.isNotEmpty ? message : 'Invalid username or password');
    }

    final userId = data['user_id'];
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      return const Failure('No token in response');
    }

    final uid =
        userId is int ? userId : (int.tryParse(userId?.toString() ?? '') ?? 0);
    await UserStorage.saveUser(uid, token);
    _api.setAuthToken(token);
    await _storage.setString(StorageKeys.isLoggedIn, 'true');
    await _storage.setString(
      StorageKeys.userJson,
      jsonEncode({
        'id': uid.toString(),
        'email': '',
        'name': null,
        'username': username.trim()
      }),
    );

    return Success(message);
  }

  /// Signup user (legacy email/register). Prefer [signupUser] for username/full_name API.
  Future<Result<UserModel>> signup(String email, String password,
      [String? name]) async {
    final result = await _api.post('auth/register', body: {
      'email': email,
      'password': password,
      if (name != null && name.isNotEmpty) 'name': name,
    });
    return await matchResult(result);
  }

  /// Signup via userSignup endpoint: username, password, full_name.
  /// Response: success 0 = error (message), success 1 = save user_id & token, return message.
  Future<Result<String>> signupUser({
    required String username,
    required String password,
    required String fullName,
  }) async {
    final result = await _api.post('userSignup', body: {
      'username': username.trim(),
      'password': password,
      'full_name': fullName.trim(),
    });

    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }

    final data = (result as Success).data;
    final success = data['success'];
    final message = data['message'] as String? ?? '';

    if (success != 1) {
      return Failure(message.isNotEmpty ? message : 'Signup failed');
    }

    final userId = data['user_id'];
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      return const Failure('No token in response');
    }

    final uid =
        userId is int ? userId : (int.tryParse(userId?.toString() ?? '') ?? 0);
    await UserStorage.saveUser(uid, token);
    _api.setAuthToken(token);
    await _storage.setString(StorageKeys.isLoggedIn, 'true');
    await _storage.setString(
      StorageKeys.userJson,
      jsonEncode({
        'id': uid.toString(),
        'email': '',
        'name': fullName.trim().isEmpty ? null : fullName.trim(),
        'username': username.trim(),
      }),
    );

    return Success(message);
  }

  /// Google login: POST [loginGoogle] with tokens and email flags (backend success 0|1 like userLogin).
  Future<Result<String>> loginWithGoogle({
    required String email,
    required String idToken,
    String? accessToken,
    bool emailVerified = false,
  }) async {
    final result = await _api.post('loginGoogle', body: {
      'email': email.trim(),
      'id_token': idToken,
      'access_token': accessToken ?? '',
      'email_verified': emailVerified,
    });

    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }

    final data = (result as Success).data;
    final success = data['success'];
    final message = data['message'] as String? ?? '';

    if (success != 1) {
      return Failure(message.isNotEmpty ? message : 'Login failed');
    }

    final userId = data['user_id'];
    final token = data['token'] as String?;
    if (token == null || token.isEmpty) {
      return const Failure('No token in response');
    }

    final uid =
        userId is int ? userId : (int.tryParse(userId?.toString() ?? '') ?? 0);
    await UserStorage.saveUser(uid, token);
    _api.setAuthToken(token);
    await _storage.setString(StorageKeys.isLoggedIn, 'true');
    await _storage.setString(
      StorageKeys.userJson,
      jsonEncode({
        'id': uid.toString(),
        'email': email.trim(),
        'name': data['display_name'] ?? data['name'],
        'username': data['username'] ?? email.trim(),
      }),
    );

    return Success(message);
  }

  /// Helper to avoid code duplication in login/signup
  Future<Result<UserModel>> matchResult(
      Result<Map<String, dynamic>> result) async {
    return switch (result) {
      Success(data: final data) => await _saveSession(data),
      Failure(message: final msg, statusCode: final code) => Failure(msg, code),
    };
  }

  /// Save session locally. UserStorage is the single source for user_id and token.
  Future<Result<UserModel>> _saveSession(Map<String, dynamic> data) async {
    final token = data['token'] as String? ?? data['access_token'] as String?;
    final userMap = data['user'] as Map<String, dynamic>? ?? data;

    if (token == null || token.isEmpty) {
      return const Failure('No token in response');
    }

    final user = UserModel.fromJson(userMap);
    final userId = int.tryParse(user.id) ?? 0;
    await UserStorage.saveUser(userId, token);
    await _storage.setString(StorageKeys.isLoggedIn, 'true');
    await _storage.setString(StorageKeys.userJson, jsonEncode(user.toJson()));
    _api.setAuthToken(token);

    return Success(user);
  }

  /// Restore session from storage. Token comes from UserStorage (single source).
  Future<bool> restoreSession() async {
    final token = await UserStorage.getToken();
    if (token == null || token.isEmpty) return false;
    _api.setAuthToken(token);
    return true;
  }

  /// Get the currently stored user from local storage (when logged in).
  Future<UserModel?> getStoredUser() async {
    final json = await _storage.getString(StorageKeys.userJson);
    if (json == null || json.isEmpty) return null;
    try {
      final map = jsonDecode(json) as Map<String, dynamic>;
      return UserModel.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  /// Change password via userChangePassword API.
  /// Requires user_id and token from UserStorage. Returns success message or failure.
  Future<Result<String>> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    final userId = await UserStorage.getUserId();
    final token = await UserStorage.getToken();
    if (userId == null || token == null || token.isEmpty) {
      return const Failure('Not logged in');
    }
    final result = await _api.post('userChangePassword', body: {
      'user_id': userId,
      'token': token,
      'current_password': currentPassword,
      'new_password': newPassword,
      'confirm_password': confirmPassword,
    });
    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }
    final data = (result as Success).data;
    final success = data['success'];
    final message = data['message'] as String? ?? '';
    if (success != 1) {
      return Failure(
          message.isNotEmpty ? message : 'Failed to change password');
    }
    return Success(message);
  }

  /// Update user info via userUpdateInfo API (display_name, email).
  /// Returns success message or failure (e.g. invalid email, email already in use).
  Future<Result<String>> updateUserInfo({
    required String displayName,
    required String email,
  }) async {
    final userId = await UserStorage.getUserId();
    final token = await UserStorage.getToken();
    if (userId == null || token == null || token.isEmpty) {
      return const Failure('Not logged in');
    }
    final result = await _api.post('userUpdateInfo', body: {
      'user_id': userId,
      'token': token,
      'display_name': displayName,
      'email': email,
    });
    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }
    final data = (result as Success).data;
    final success = data['success'];
    final message = data['message'] as String? ?? '';
    if (success != 1) {
      return Failure(message.isNotEmpty ? message : 'Failed to update info');
    }
    return Success(message);
  }

  /// Update stored user display name and email (local only). Call after profile API if needed.
  Future<void> updateStoredUser({String? displayName, String? email}) async {
    final user = await getStoredUser();
    if (user == null) return;
    final updated = UserModel(
      id: user.id,
      email: email ?? user.email,
      displayName: displayName ?? user.displayName,
      username: user.username,
      totalPurchasedVideos: user.totalPurchasedVideos,
      totalPurchasedAmount: user.totalPurchasedAmount,
      membership: user.membership,
    );
    await _storage.setString(
        StorageKeys.userJson, jsonEncode(updated.toJson()));
  }

  /// Fetch full user profile from userAccount API (GET; user_info with total_purchased_videos, membership, etc.).
  /// Saves to local storage and returns the user. Call after login or when opening account screen.
  Future<Result<UserModel>> fetchUserAccount() async {
    final userId = await UserStorage.getUserId();
    final token = await UserStorage.getToken();
    if (userId == null || token == null || token.isEmpty) {
      return const Failure('Not logged in');
    }
    final result = await _api.get('userAccount', queryParameters: {
      'user_id': userId.toString(),
      'token': token,
    });
    if (result case Failure(message: final msg, statusCode: final code)) {
      return Failure(msg, code);
    }
    final data = (result as Success).data;
    // API returns { success: 1, user: { user_id, username, display_name, ... } }
    final userMap = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : (data['user_info'] is Map<String, dynamic>
            ? data['user_info'] as Map<String, dynamic>
            : data as Map<String, dynamic>);
    final user = UserModel.fromJson(userMap);
    await _storage.setString(StorageKeys.userJson, jsonEncode(user.toJson()));
    return Success(user);
  }

  /// Clear session and token. UserStorage is the single source for user_id and token.
  Future<void> logout() async {
    try {
      await _clearGoogleSession?.call();
    } catch (_) {}
    await UserStorage.clearUser();
    await _storage.remove(StorageKeys.isLoggedIn);
    await _storage.remove(StorageKeys.userJson);
    _api.setAuthToken(null);
  }
}
