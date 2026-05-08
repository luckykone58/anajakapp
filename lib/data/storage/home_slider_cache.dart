import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/home_slider_model.dart';
import 'storage_keys.dart';

/// Persists last successful home sliders for offline / failed-refresh fallback.
class HomeSliderCache {
  HomeSliderCache._();

  static List<HomeSliderModel>? read(SharedPreferences prefs) {
    final raw = prefs.getString(StorageKeys.homeSlidersCacheJson);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(HomeSliderModel.fromJson)
          .toList();
    } catch (_) {
      return null;
    }
  }

  static Future<void> write(
      SharedPreferences prefs, List<HomeSliderModel> sliders) async {
    if (sliders.isEmpty) return;
    final encoded = jsonEncode(sliders.map((e) => e.toJson()).toList());
    await prefs.setString(StorageKeys.homeSlidersCacheJson, encoded);
  }
}
