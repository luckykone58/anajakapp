import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/home_slider_model.dart';

/// Fetches home sliders from GET .../getHomeSliders (returns JSON array).
/// Requests up to 10 posts via per_page=10.
class HomeSlidersService {
  static const int defaultPerPage = 10;

  /// Single attempt with explicit timeout (used by [getHomeSlidersWithRetry]).
  Future<Result<List<HomeSliderModel>>> getHomeSliders({
    Duration? timeout,
  }) =>
      _fetchOnce(
          timeout: timeout ?? Duration(seconds: AppConfig.apiTimeoutSeconds));

  /// Retries on failure/timeout with backoff; does not throw [NoInternetException] —
  /// returns [Failure] so UI can fall back to cache.
  Future<Result<List<HomeSliderModel>>> getHomeSlidersWithRetry({
    int maxAttempts = AppConfig.homeSlidersMaxAttempts,
    Duration? timeoutPerAttempt,
  }) async {
    final perTry = timeoutPerAttempt ??
        Duration(seconds: AppConfig.homeSlidersTimeoutSeconds);
    Object? lastErr;
    for (var attempt = 1; attempt <= maxAttempts; attempt++) {
      try {
        final r = await _fetchOnce(timeout: perTry);
        switch (r) {
          case Success<List<HomeSliderModel>>():
            return r;
          case Failure<List<HomeSliderModel>>(:final message):
            lastErr = message;
        }
      } catch (e) {
        lastErr = e;
        if (isNoInternetError(e)) {
          lastErr = 'No internet connection';
        }
      }
      if (attempt < maxAttempts) {
        await Future<void>.delayed(Duration(milliseconds: 350 * attempt));
      }
    }
    return Failure(lastErr?.toString() ??
        'getHomeSliders failed after $maxAttempts attempts');
  }

  Future<Result<List<HomeSliderModel>>> _fetchOnce(
      {required Duration timeout}) async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getHomeSliders').replace(
        queryParameters: {'per_page': '$defaultPerPage'},
      );
      final res = await http
          .get(uri, headers: {'Accept': 'application/json'}).timeout(timeout);

      if (AppConfig.debug) {
        print(
            '[API] GET getHomeSliders statusCode=${res.statusCode} response=${res.body}');
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        return Failure('HTTP ${res.statusCode}', res.statusCode);
      }

      final decoded = jsonDecode(res.body);
      final List<dynamic> list = decoded is List
          ? decoded
          : (decoded is Map && decoded['data'] != null)
              ? decoded['data'] as List<dynamic>
              : [];

      final sliders = list
          .whereType<Map<String, dynamic>>()
          .map((e) => HomeSliderModel.fromJson(e))
          .take(defaultPerPage)
          .toList();
      return Success(sliders);
    } on TimeoutException {
      return Failure('Request timed out after ${timeout.inSeconds}s');
    } catch (e) {
      if (isNoInternetError(e)) {
        return Failure('No internet connection');
      }
      return Failure(e.toString());
    }
  }
}
