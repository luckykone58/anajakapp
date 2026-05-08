import 'dart:convert';
import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';

/// Base HTTP client for API calls. All services use this; no API logic in UI.
class ApiClient {
  ApiClient({String? baseUrl, String? authToken})
      : _baseUrl = baseUrl ?? AppConfig.apiBaseUrl,
        _authToken = authToken;

  final String _baseUrl;
  String? _authToken;

  void setAuthToken(String? token) {
    _authToken = token;
  }

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_authToken != null && _authToken!.isNotEmpty)
          'Authorization': 'Bearer $_authToken',
      };

  static void _log(String message, {bool error = false}) {
    final allow = kDebugMode || AppConfig.logApiInRelease || error;
    if (!allow) return;
    developer.log(message, name: 'AnajakAPI');
  }

  Future<Result<Map<String, dynamic>>> get(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    try {
      final base = _baseUrl.endsWith('/') ? _baseUrl : '$_baseUrl/';
      final uri =
          Uri.parse('$base${path.startsWith('/') ? path.substring(1) : path}')
              .replace(queryParameters: queryParameters);
      _log('GET $uri');
      final res = await http
          .get(uri, headers: _headers)
          .timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));
      if (AppConfig.debug) {
        _log('GET $path → ${res.statusCode} body=${res.body}');
      } else {
        _log('GET $path → ${res.statusCode} bytes=${res.body.length}');
      }
      return _handleResponse(res);
    } catch (e, st) {
      _log('GET $path FAILED: $e', error: true);
      developer.log('', name: 'AnajakAPI', error: e, stackTrace: st);
      if (isNoInternetError(e)) throw NoConnectionException();
      return Failure(e.toString());
    }
  }

  Future<Result<Map<String, dynamic>>> post(
    String path, {
    Map<String, dynamic>? body,
  }) async {
    try {
      final base = _baseUrl.endsWith('/') ? _baseUrl : '$_baseUrl/';
      final uri =
          Uri.parse('$base${path.startsWith('/') ? path.substring(1) : path}');
      _log('POST $uri');
      final res = await http
          .post(
            uri,
            headers: _headers,
            body: body != null ? jsonEncode(body) : null,
          )
          .timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));
      if (AppConfig.debug) {
        _log('POST $path → ${res.statusCode} body=${res.body}');
      } else {
        _log('POST $path → ${res.statusCode} bytes=${res.body.length}');
      }
      return _handleResponse(res);
    } catch (e, st) {
      _log('POST $path FAILED: $e', error: true);
      developer.log('', name: 'AnajakAPI', error: e, stackTrace: st);
      if (isNoInternetError(e)) throw NoConnectionException();
      return Failure(e.toString());
    }
  }

  Result<Map<String, dynamic>> _handleResponse(http.Response res) {
    late final Map<String, dynamic> decoded;
    try {
      decoded = res.body.isEmpty
          ? <String, dynamic>{}
          : (jsonDecode(res.body) as Map<String, dynamic>? ?? {});
    } catch (_) {
      final snippet =
          res.body.length > 160 ? '${res.body.substring(0, 160)}…' : res.body;
      _log('Non-JSON response ${res.statusCode}: $snippet', error: true);
      return Failure(
          'Invalid JSON response (${res.statusCode})', res.statusCode);
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return Success(decoded);
    }
    final message = decoded['message'] as String? ??
        decoded['error'] as String? ??
        'Request failed';
    return Failure(message, res.statusCode);
  }
}
