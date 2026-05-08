import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Shared disk cache for remote movie/slider images (~300 objects, 14-day stale).
class AppImageCache {
  AppImageCache._();

  static final CacheManager manager = CacheManager(
    Config(
      'anajak_movie_images',
      stalePeriod: const Duration(days: 14),
      maxNrOfCacheObjects: 300,
      fileService: HttpFileService(),
    ),
  );
}
