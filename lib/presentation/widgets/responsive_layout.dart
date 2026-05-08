import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'app_cached_cover_image.dart';

/// Clamps system / OEM text scaling so Rows/Columns with fixed heights don’t overflow
/// on devices with aggressive “Display size” or font scale (e.g. some OnePlus / Samsung builds).
///
/// Does **not** disable accessibility: only caps very large scales. Tune [minScale] / [maxScale] if needed.
Widget clampAppTextScale({
  required BuildContext context,
  required Widget child,
  double minScale = 0.85,
  double maxScale = 1.25,
}) {
  final mq = MediaQuery.of(context);
  final factor = mq.textScaler.scale(1.0);
  final clamped = factor.clamp(minScale, maxScale);
  if ((clamped - factor).abs() < 0.001) return child;
  return MediaQuery(
    data: mq.copyWith(textScaler: TextScaler.linear(clamped)),
    child: child,
  );
}

/// Max width for readable content on phones and tablets (padding excluded by caller).
double responsiveContentMaxWidth(
  BuildContext context, {
  double horizontalPadding = 40,
  double absoluteMax = 560,
}) {
  final w = MediaQuery.sizeOf(context).width - horizontalPadding;
  return math.min(absoluteMax, w.clamp(0, double.infinity));
}

/// Fraction of screen width (clamped), useful for cards in a Row/ListView.
double fractionOfScreenWidth(
  BuildContext context,
  double fraction, {
  double minPx = 0,
  double? maxPx,
}) {
  final w = MediaQuery.sizeOf(context).width * fraction;
  if (maxPx != null) return w.clamp(minPx, maxPx);
  return math.max(minPx, w);
}

// --- Sample / reusable image: fits parent width, fixed aspect, no overflow ---

/// Cached network image that **never exceeds** parent width/height, preserves [aspectRatio],
/// uses [BoxFit.cover] by default (fills frame, crops edges — good for posters).
///
/// **Usage:** Put inside `Column`/`ListView` with bounded horizontal constraints (e.g. after `Padding`).
/// For full-bleed width: wrap with `SizedBox(width: double.infinity)` inside a parent that passes max width.
///
/// ```dart
/// ResponsiveAspectImage(
///   imageUrl: url,
///   aspectRatio: 2 / 3, // poster
///   borderRadius: BorderRadius.circular(12),
/// )
/// ```
class ResponsiveAspectImage extends StatelessWidget {
  const ResponsiveAspectImage({
    super.key,
    required this.imageUrl,
    this.aspectRatio = 16 / 9,
    this.fit = BoxFit.cover,
    this.borderRadius,
    this.minHeight = 0,
    this.maxHeight = double.infinity,
  });

  final String imageUrl;
  final double aspectRatio;
  final BoxFit fit;
  final BorderRadius? borderRadius;
  final double minHeight;
  final double maxHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0) {
          maxW = MediaQuery.sizeOf(context).width;
        }
        var h = maxW / aspectRatio;
        if (h < minHeight) h = minHeight;
        if (h > maxHeight && maxHeight.isFinite) {
          h = maxHeight;
        }
        Widget img = AppCachedCoverImage(
          imageUrl: imageUrl,
          width: maxW,
          height: h,
          fit: fit,
          memCacheWidth: (maxW * MediaQuery.devicePixelRatioOf(context))
              .round()
              .clamp(120, 1600),
        );
        if (borderRadius != null) {
          img = ClipRRect(borderRadius: borderRadius!, child: img);
        }
        return SizedBox(width: maxW, height: h, child: img);
      },
    );
  }
}

/// Entire image visible inside the frame ([BoxFit.contain]); may letterbox. Bounded by parent width/height.
class ResponsiveContainImage extends StatelessWidget {
  const ResponsiveContainImage({
    super.key,
    required this.imageUrl,
    this.aspectRatio = 16 / 9,
    this.borderRadius,
  });

  final String imageUrl;
  final double aspectRatio;
  final BorderRadius? borderRadius;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        var maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0) {
          maxW = MediaQuery.sizeOf(context).width;
        }
        var maxH = constraints.maxHeight;
        if (!maxH.isFinite || maxH <= 0) {
          maxH = maxW / aspectRatio;
        }
        Widget img = AppCachedCoverImage(
          imageUrl: imageUrl,
          fit: BoxFit.contain,
          width: maxW,
          height: maxH,
          memCacheWidth: (maxW * MediaQuery.devicePixelRatioOf(context))
              .round()
              .clamp(120, 1600),
        );
        if (borderRadius != null) {
          img = ClipRRect(borderRadius: borderRadius!, child: img);
        }
        return SizedBox(width: maxW, height: maxH, child: img);
      },
    );
  }
}
