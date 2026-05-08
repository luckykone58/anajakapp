import 'dart:math' as math;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../data/models/movie_model.dart';
import 'app_image_cache.dart';

/// Precache next [ahead] poster URLs in a horizontal list (scroll-based).
void precacheMoviePostersAhead(
  BuildContext context,
  List<MovieModel> movies,
  int visibleIndex, {
  int ahead = 8,
  int memCacheWidthPx = 400,
}) {
  if (!context.mounted || movies.isEmpty) return;
  final end = math.min(visibleIndex + ahead + 1, movies.length);
  for (var i = visibleIndex + 1; i < end; i++) {
    final url = movies[i].posterUrl?.trim();
    if (url == null || url.isEmpty) continue;
    final provider = CachedNetworkImageProvider(
      url,
      cacheManager: AppImageCache.manager,
    );
    precacheImage(
      provider,
      context,
      size: Size(memCacheWidthPx.toDouble(), memCacheWidthPx * 1.5),
    );
  }
}

/// Precache neighbor slider backgrounds (circular index).
void precacheSliderBackgroundsAhead(
  BuildContext context,
  List<String> urls, {
  required int centerIndex,
  int ahead = 8,
  double decodeWidth = 800,
}) {
  if (!context.mounted || urls.isEmpty) return;
  final n = urls.length;
  for (var k = 1; k <= ahead; k++) {
    final idx = (centerIndex + k) % n;
    final url = urls[idx].trim();
    if (url.isEmpty) continue;
    precacheImage(
      CachedNetworkImageProvider(url, cacheManager: AppImageCache.manager),
      context,
      size: Size(decodeWidth, decodeWidth * 1.4),
    );
  }
}
