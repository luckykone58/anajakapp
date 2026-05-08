import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// One video rendition from an HLS master playlist (#EXT-X-STREAM-INF + URI).
class HlsVariant {
  const HlsVariant({
    required this.label,
    required this.height,
    required this.bandwidth,
    required this.uri,
  });

  final String label;
  final int height;
  final int bandwidth;
  final Uri uri;
}

/// Parses master.m3u8 for multiple resolutions (1080/720/480 etc.).
///
/// Supports your layout: comment lines like `# 1080p` before each
/// `#EXT-X-STREAM-INF`, blank lines, and masters with **1, 2, or 3** renditions
/// (master1 / master2 / master3 style).
abstract class HlsMasterParser {
  static Future<List<HlsVariant>> parseVariants(
    String masterUrl, {
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse(masterUrl);
    final res = await http.get(uri, headers: headers ?? {});
    debugPrint(
        '[HLS Parser] GET master status=${res.statusCode} url=${uri.toString().length > 100 ? '${uri.toString().substring(0, 100)}...' : uri}');
    if (res.statusCode < 200 || res.statusCode >= 300) {
      debugPrint('[HLS Parser] FAIL: bad HTTP status → 0 qualities');
      return [];
    }
    // Use bodyBytes: CDN may send duplicate Content-Type (e.g. two mpegurl types) which breaks res.body.
    final body = utf8.decode(res.bodyBytes).replaceAll('\r\n', '\n');
    if (!body.contains('#EXT-X-STREAM-INF')) {
      debugPrint(
          '[HLS Parser] No #EXT-X-STREAM-INF (media playlist or empty?) bodyLen=${body.length} → 0 qualities');
      return [];
    }
    final lines = body.split('\n');
    final raw = <HlsVariant>[];
    final rawBandwidthOnly = <({int bw, Uri u, String? label})>[];
    String? streamInfLine;

    /// From preceding line e.g. `# 1080p` (any `#` line that is not `#EXT-...`).
    String? pendingCommentLabel;
    for (final line in lines) {
      final l = line.trim();
      final fromComment = _qualityLabelFromCommentLine(l);
      if (fromComment != null) {
        pendingCommentLabel = fromComment;
        continue;
      }
      if (l.startsWith('#EXT-X-STREAM-INF:')) {
        streamInfLine = l;
      } else if (l.startsWith('#EXT-X-I-FRAME-STREAM-INF:')) {
        streamInfLine = null;
      } else if (l.isNotEmpty && !l.startsWith('#') && streamInfLine != null) {
        final variantUri = uri.resolve(l);
        final height = _parseHeight(streamInfLine);
        final bw = _parseBandwidth(streamInfLine);
        final label =
            (pendingCommentLabel != null && pendingCommentLabel!.isNotEmpty)
                ? pendingCommentLabel!
                : _labelForHeight(height);
        pendingCommentLabel = null;
        if (height > 0) {
          raw.add(HlsVariant(
            label: label,
            height: height,
            bandwidth: bw,
            uri: variantUri,
          ));
        } else if (bw > 0 && !_isAudioOnlyStream(streamInfLine)) {
          rawBandwidthOnly.add((bw: bw, u: variantUri, label: label));
        }
        streamInfLine = null;
      } else if (l.isNotEmpty && !l.startsWith('#')) {
        streamInfLine = null;
      }
    }
    debugPrint(
        '[HLS Parser] streams with RESOLUTION: ${raw.length}, bandwidth-only: ${rawBandwidthOnly.length}');
    if (raw.isEmpty && rawBandwidthOnly.isNotEmpty) {
      rawBandwidthOnly.sort((a, b) => b.bw.compareTo(a.bw));
      const tierLabels = ['1080p', '720p', '480p', '360p'];
      final out = List.generate(
        rawBandwidthOnly.length,
        (i) => HlsVariant(
          label: rawBandwidthOnly[i].label ??
              (i < tierLabels.length ? tierLabels[i] : '${i + 1}'),
          height: 2000 - i,
          bandwidth: rawBandwidthOnly[i].bw,
          uri: rawBandwidthOnly[i].u,
        ),
      );
      debugPrint(
          '[HLS Parser] Using bandwidth tiers → ${out.length} qualities: ${out.map((e) => e.label).join(", ")}');
      return out;
    }
    if (raw.isEmpty) {
      debugPrint('[HLS Parser] No video variants parsed → 0 qualities');
      return [];
    }
    final byHeight = <int, HlsVariant>{};
    for (final v in raw) {
      final e = byHeight[v.height];
      if (e == null || v.bandwidth > e.bandwidth) {
        byHeight[v.height] = v;
      }
    }
    final list = byHeight.values.toList()
      ..sort((a, b) => b.height.compareTo(a.height));
    debugPrint(
        '[HLS Parser] After dedupe by height: ${list.length} qualities (was ${raw.length} raw) → ${list.map((e) => '${e.label}(${e.height}p)').join(", ")}');
    debugPrint(
        '[HLS Parser] Final: ${list.length} quality option(s) (1=play variant only, 2+=selector)');
    return list;
  }

  /// Lines like `# 1080p`, `#720p` before `#EXT-X-STREAM-INF`.
  static String? _qualityLabelFromCommentLine(String l) {
    if (!l.startsWith('#') || l.startsWith('#EXT')) return null;
    final rest = l.substring(1).trim();
    if (rest.isEmpty) return null;
    return rest;
  }

  static int _parseHeight(String line) {
    final m = RegExp(r'RESOLUTION=(\d+)x(\d+)', caseSensitive: false)
        .firstMatch(line);
    if (m != null) {
      return int.tryParse(m.group(2) ?? '') ?? 0;
    }
    return 0;
  }

  static int _parseBandwidth(String line) {
    final m = RegExp(r'BANDWIDTH=(\d+)', caseSensitive: false).firstMatch(line);
    if (m != null) {
      return int.tryParse(m.group(1) ?? '') ?? 0;
    }
    return 0;
  }

  static bool _isAudioOnlyStream(String line) {
    final m =
        RegExp(r'CODECS="([^"]*)"', caseSensitive: false).firstMatch(line);
    if (m == null) return false;
    final c = m.group(1)!.toLowerCase();
    final hasVideo = c.contains('avc') ||
        c.contains('hev') ||
        c.contains('hvc') ||
        c.contains('vp09');
    final audioish = c.contains('mp4a') || c.contains('opus');
    return audioish && !hasVideo;
  }

  static String _labelForHeight(int h) {
    if (h >= 1080) return '1080p';
    if (h >= 720) return '720p';
    if (h >= 480) return '480p';
    if (h >= 360) return '360p';
    return '${h}p';
  }
}
