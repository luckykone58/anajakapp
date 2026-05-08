import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_config.dart';
import '../../core/errors/no_internet_exception.dart';
import '../../core/helpers/result.dart';
import '../models/bakong_settings.dart';

/// Fetches app settings from mobile API GET getBakong.
/// Response: success 1, data = { bakong_name, bakong_account_id, bakong_phone, bank_name, bakong_token }.
class SettingsService {
  Future<Result<BakongSettings>> getBakong() async {
    try {
      final base = AppConfig.mobileApiBaseUrl.endsWith('/')
          ? AppConfig.mobileApiBaseUrl
          : '${AppConfig.mobileApiBaseUrl}/';
      final uri = Uri.parse('${base}getBakong');
      final res = await http.get(uri, headers: {
        'Accept': 'application/json'
      }).timeout(Duration(seconds: AppConfig.apiTimeoutSeconds));

      if (AppConfig.debug) {
        print(
            '[API] GET getBakong statusCode=${res.statusCode} response=${res.body}');
      }

      final raw = res.body.isEmpty ? null : jsonDecode(res.body);
      final decoded = raw is Map<String, dynamic> ? raw : <String, dynamic>{};

      final success = decoded['success'];
      if (success != 1) {
        final message = decoded['message'] as String? ?? 'Request failed';
        return Failure(message, res.statusCode);
      }

      final data = decoded['data'];
      if (data is! Map<String, dynamic>) {
        return const Failure('Invalid getBakong response');
      }

      final settings = BakongSettings.fromJson(data);
      return Success(settings);
    } catch (e) {
      if (isNoInternetError(e)) throw NoInternetException();
      return Failure(e.toString());
    }
  }
}
