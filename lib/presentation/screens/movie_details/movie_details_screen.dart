import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:chewie/chewie.dart';
import 'package:video_player/video_player.dart';
import '../../../core/config/bakong_config.dart';
import '../../../core/helpers/hls_master_parser.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/movie_details_model.dart';
import '../../../data/storage/user_storage.dart';
import '../khqr_payment/khqr_payment_screen.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_cached_cover_image.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/cast_card.dart';
import '../../widgets/precaching_horizontal_movie_list.dart';
import '../../widgets/top_nav_icon_buttons.dart';

/// Headers some HLS servers require; also helps avoid Source error when server blocks default client.
const Map<String, String> _kHlsHeaders = {
  'User-Agent':
      'Mozilla/5.0 (Linux; Android 10) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.120 Mobile Safari/537.36',
  'Accept': 'application/vnd.apple.mpegurl, application/mpegurl, */*',
};

/// Appends `app=1` to stream URLs used by the player.
///
/// - If `app=1` already exists, returns the original URL.
/// - If the URL already has query params, appends `&app=1`.
/// - Otherwise appends `?app=1`.
String buildSecureUrl(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty || trimmed.contains('app=1')) {
    return trimmed;
  }
  return trimmed.contains('?') ? '$trimmed&app=1' : '$trimmed?app=1';
}

class MovieDetailsScreen extends ConsumerStatefulWidget {
  const MovieDetailsScreen({super.key, required this.movieId});

  final String movieId;

  @override
  ConsumerState<MovieDetailsScreen> createState() => _MovieDetailsScreenState();
}

class _MovieDetailsScreenState extends ConsumerState<MovieDetailsScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _videoInitStarted = false;
  int _videoLoadToken = 0;

  /// URL currently loading or playing (trailer vs stream after purchase).
  String? _activeVideoUrl;
  List<HlsVariant>? _hlsVariants;
  int _selectedHlsIndex = 0;

  @override
  void dispose() {
    _videoLoadToken++;
    final chewie = _chewieController;
    final video = _videoController;
    _chewieController = null;
    _videoController = null;
    chewie?.dispose();
    if (video != null) {
      unawaited(video.pause().catchError((_) {}));
      unawaited(video.dispose());
    }
    super.dispose();
  }

  void _syncVideoWithDetails(MovieDetailsModel details) {
    final purchased = details.purchased == true;
    final stream = details.streamVideo?.trim() ?? '';
    final trailer = details.trailer?.trim() ?? '';
    final String? targetUrl;
    if (purchased && stream.isNotEmpty) {
      targetUrl = buildSecureUrl(stream);
    } else if (purchased && stream.isEmpty && trailer.isNotEmpty) {
      targetUrl = buildSecureUrl(trailer);
    } else if (!purchased && trailer.isNotEmpty) {
      targetUrl = buildSecureUrl(trailer);
    } else {
      targetUrl = null;
    }
    debugPrint(
      '[MovieDetails] _syncVideo: purchased=$purchased (details.purchased=${details.purchased}) | '
      'hasStream=${stream.isNotEmpty} hasTrailer=${trailer.isNotEmpty} → '
      'targetUrl=${targetUrl == null ? "null" : (targetUrl.length > 50 ? "${targetUrl.substring(0, 50)}..." : targetUrl)} | '
      'behavior: ${targetUrl == stream ? "AUTOPLAY full stream" : (targetUrl == trailer ? "trailer only" : "no video")}',
    );
    if (targetUrl == _activeVideoUrl &&
        (targetUrl == null
            ? _videoController == null
            : _videoController != null || _videoInitStarted)) {
      return;
    }
    _activeVideoUrl = targetUrl;
    unawaited(_loadVideo(targetUrl));
  }

  void _switchHlsQuality(int index) {
    if (_hlsVariants == null || index < 0 || index >= _hlsVariants!.length) {
      return;
    }
    if (index == _selectedHlsIndex) return;
    final pos = _videoController?.value.position ?? Duration.zero;
    final playing = _videoController?.value.isPlaying ?? true;
    _selectedHlsIndex = index;
    if (mounted) setState(() {});
    unawaited(
      _replaceActiveVideo(
        uri: _hlsVariants![index].uri,
        useFormatHint: true,
        seekTo: pos,
        autoPlayAfterInit: playing,
      ),
    );
  }

  Future<void> _disposeActivePlayer() async {
    final chewie = _chewieController;
    final video = _videoController;
    _chewieController = null;
    _videoController = null;
    _videoInitStarted = false;

    try {
      await video?.pause();
    } catch (e) {
      debugPrint('[MovieDetails] pause before dispose failed: $e');
    }

    chewie?.dispose();
    if (video != null) {
      await video.dispose();
    }
  }

  Future<void> _loadVideo(String? videoUrl) async {
    final loadToken = ++_videoLoadToken;
    _hlsVariants = null;
    _selectedHlsIndex = 0;
    await _disposeActivePlayer();
    if (!mounted || loadToken != _videoLoadToken) return;
    final secureUrl =
        videoUrl == null || videoUrl.isEmpty ? null : buildSecureUrl(videoUrl);
    if (secureUrl == null || secureUrl.isEmpty) {
      setState(() {});
      return;
    }
    _initVideoPlayer(secureUrl, loadToken: loadToken);
  }

  Future<void> _replaceActiveVideo({
    required Uri uri,
    required bool useFormatHint,
    Duration? seekTo,
    bool autoPlayAfterInit = true,
  }) async {
    final loadToken = ++_videoLoadToken;
    await _disposeActivePlayer();
    if (!mounted || loadToken != _videoLoadToken) return;
    _videoInitStarted = true;
    _initVideoPlayerWithOptions(
      uri,
      useFormatHint: useFormatHint,
      seekTo: seekTo,
      autoPlayAfterInit: autoPlayAfterInit,
      loadToken: loadToken,
    );
  }

  void _openHlsQualityPicker(BuildContext context) {
    final variants = _hlsVariants;
    if (variants == null || variants.length < 2) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.screenHorizontal,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  'គុណភាពវីដេអូ',
                  style: GoogleFonts.hanuman(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              ...List.generate(variants.length, (i) {
                final v = variants[i];
                final selected = i == _selectedHlsIndex;
                return ListTile(
                  leading: Icon(
                    Icons.hd,
                    color:
                        selected ? AppColors.navGold : AppColors.textSecondary,
                  ),
                  title: Text(
                    v.label,
                    style: TextStyle(
                      color:
                          selected ? AppColors.navGold : AppColors.textPrimary,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                  trailing: selected
                      ? Icon(Icons.check_circle, color: AppColors.navGold)
                      : null,
                  onTap: () {
                    Navigator.pop(ctx);
                    _switchHlsQuality(i);
                  },
                );
              }),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _initVideoPlayer(String? videoUrl, {required int loadToken}) {
    debugPrint(
        '[MovieDetails] _initVideoPlayer called. videoUrl: ${videoUrl == null ? "null" : (videoUrl.isEmpty ? "empty" : "${videoUrl.length} chars")}, _videoInitStarted: $_videoInitStarted');
    if (videoUrl == null || videoUrl.isEmpty || _videoInitStarted) {
      debugPrint(
          '[MovieDetails] Skipping video init: ${videoUrl == null ? "URL is null" : videoUrl.isEmpty ? "URL is empty" : "already started"}');
      return;
    }
    _videoInitStarted = true;
    if (videoUrl.length < 200) {
      debugPrint('[MovieDetails] Retrieving video from: $videoUrl');
    } else {
      debugPrint(
          '[MovieDetails] Retrieving video from: ${videoUrl.substring(0, 80)}... (${videoUrl.length} chars)');
    }

    final secureUrl = buildSecureUrl(videoUrl);
    final uri = Uri.parse(secureUrl);
    final isHls = secureUrl.toLowerCase().contains('.m3u8');
    http.get(uri, headers: _kHlsHeaders).then((res) {
      final text = utf8.decode(res.bodyBytes);
      final bodyStart = text.length > 80 ? '${text.substring(0, 80)}...' : text;
      debugPrint(
          '[MovieDetails] Stream URL pre-check: status=${res.statusCode}, bodyStart=$bodyStart');
    }).catchError((Object e) {
      debugPrint('[MovieDetails] Stream URL pre-check FAILED: $e');
    });

    unawaited(
      _startVideoPlayback(secureUrl, isHls: isHls, loadToken: loadToken),
    );
  }

  Future<void> _startVideoPlayback(String videoUrl,
      {required bool isHls, required int loadToken}) async {
    final secureUrl = buildSecureUrl(videoUrl);
    Uri playUri = Uri.parse(secureUrl);
    if (isHls) {
      try {
        final variants = await HlsMasterParser.parseVariants(secureUrl,
            headers: _kHlsHeaders);
        if (!mounted || loadToken != _videoLoadToken) return;
        debugPrint('');
        debugPrint('========== MOVIE DETAILS / HLS QUALITY DEBUG ==========');
        debugPrint('Master URL: $secureUrl');
        debugPrint('Parsed quality count: ${variants.length}');
        for (var i = 0; i < variants.length; i++) {
          final v = variants[i];
          debugPrint(
              '  [$i] label=${v.label} height=${v.height} bandwidth=${v.bandwidth}');
        }
        debugPrint(
            'Quality selector UI: ${variants.length >= 2}  |  Single-rendition master: ${variants.length == 1} → play sub-playlist directly');
        debugPrint('======================================================');
        debugPrint('');
        if (variants.length >= 2) {
          setState(() {
            _hlsVariants = variants;
            _selectedHlsIndex = 0;
          });
          playUri = variants.first.uri;
        } else if (variants.length == 1) {
          // master with only 1080 OR only 720 etc. — no selector; load that .m3u8 directly
          setState(() {
            _hlsVariants = null;
            _selectedHlsIndex = 0;
          });
          playUri = variants.first.uri;
        } else {
          setState(() {
            _hlsVariants = null;
            _selectedHlsIndex = 0;
          });
        }
      } catch (e, st) {
        debugPrint('[MovieDetails] HLS master parse failed: $e\n$st');
        if (mounted) {
          setState(() {
            _hlsVariants = null;
            _selectedHlsIndex = 0;
          });
        }
      }
    } else if (mounted) {
      debugPrint('[MovieDetails] HLS quality: skipped (not .m3u8 URL)');
      setState(() {
        _hlsVariants = null;
        _selectedHlsIndex = 0;
      });
    }
    if (!mounted || loadToken != _videoLoadToken) return;
    _initVideoPlayerWithOptions(
      playUri,
      useFormatHint: isHls,
      seekTo: null,
      autoPlayAfterInit: true,
      loadToken: loadToken,
    );
  }

  void _initVideoPlayerWithOptions(
    Uri uri, {
    required bool useFormatHint,
    required int loadToken,
    Duration? seekTo,
    bool autoPlayAfterInit = true,
  }) {
    debugPrint(
        '[MovieDetails] Creating controller (formatHint: $useFormatHint) uri=$uri');
    final controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: false),
      formatHint: useFormatHint ? VideoFormat.hls : null,
      httpHeaders: _kHlsHeaders,
    );
    _videoController = controller;
    controller.initialize().then((_) async {
        debugPrint('[MovieDetails] Streaming video initialized successfully.');
        if (!mounted ||
            loadToken != _videoLoadToken ||
            !identical(_videoController, controller)) {
          await controller.pause().catchError((_) {});
          await controller.dispose();
          return;
        }
        if (seekTo != null && seekTo > Duration.zero) {
          try {
            await controller.seekTo(seekTo);
          } catch (e) {
            debugPrint('[MovieDetails] seekTo failed: $e');
          }
        }
        _chewieController?.dispose();
        _chewieController = ChewieController(
          videoPlayerController: controller,
          autoPlay: autoPlayAfterInit,
          looping: false,
          aspectRatio: controller.value.aspectRatio,
          showControls: true,
        );
        _videoInitStarted = false;
        if (mounted) setState(() {});
      }).catchError((Object err, StackTrace? st) {
        debugPrint('[MovieDetails] Streaming video init FAILED: $err');
        if (st != null) debugPrint('[MovieDetails] StackTrace: $st');
        if (loadToken != _videoLoadToken) return;
        _videoInitStarted = false;
        if (!useFormatHint && mounted) {
          debugPrint(
              '[MovieDetails] Retrying with formatHint: VideoFormat.hls');
          _initVideoPlayerWithOptions(
            uri,
            useFormatHint: true,
            loadToken: loadToken,
            seekTo: seekTo,
            autoPlayAfterInit: autoPlayAfterInit,
          );
        } else if (mounted) {
          setState(() {});
        }
      });
  }

  @override
  Widget build(BuildContext context) {
    final detailsAsync = ref.watch(movieDetailsProvider(widget.movieId));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
          child: TopNavBackIconButton(
            onPressed: () =>
                context.canPop() ? context.pop() : context.go(AppRoutes.home),
          ),
        ),
        title: Text(
          detailsAsync.when(
            data: (d) => d?.title ?? 'ភាពយន្ត',
            loading: () => 'ភាពយន្ត',
            error: (_, __) => 'ភាពយន្ត',
          ),
          style: GoogleFonts.hanuman(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (_hlsVariants != null && _hlsVariants!.length >= 2)
            Padding(
              padding:
                  const EdgeInsets.only(right: AppSpacing.screenHorizontal),
              child: IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                alignment: Alignment.centerRight,
                icon: const Icon(Icons.high_quality,
                    color: AppColors.navGold, size: 28),
                tooltip: 'គុណភាពវីដេអូ (1080 / 720 / 480)',
                onPressed: () => _openHlsQualityPicker(context),
              ),
            ),
        ],
      ),
      body: detailsAsync.when(
        data: (details) {
          if (details == null) {
            return const Center(
              child: Text('Could not load movie.',
                  style: TextStyle(color: AppColors.textSecondary)),
            );
          }
          final hasTrailer =
              details.trailer != null && details.trailer!.trim().isNotEmpty;
          final hasStream = details.streamVideo != null &&
              details.streamVideo!.trim().isNotEmpty;
          final expectingVideo =
              (details.purchased == true && (hasStream || hasTrailer)) ||
                  (details.purchased != true && hasTrailer);
          debugPrint(
            '[MovieDetails] Movie details loaded. movieId: ${widget.movieId} | '
            'trailer: $hasTrailer | stream: $hasStream | purchased: ${details.purchased} (type: ${details.purchased.runtimeType}) | '
            '→ show full-stream in hero: ${details.purchased == true && hasStream} | show pay button: ${details.purchased != true && hasStream}',
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncVideoWithDetails(details);
          });
          return _MovieDetailContent(
            details: details,
            movieId: widget.movieId,
            chewieController: _chewieController,
            expectingVideo: expectingVideo,
            selectedHlsLabel: (_hlsVariants != null &&
                    _selectedHlsIndex >= 0 &&
                    _selectedHlsIndex < _hlsVariants!.length)
                ? _hlsVariants![_selectedHlsIndex].label
                : null,
            onOpenHlsQuality: _hlsVariants != null && _hlsVariants!.length >= 2
                ? () => _openHlsQualityPicker(context)
                : null,
            onPaymentSuccess: () =>
                ref.invalidate(movieDetailsProvider(widget.movieId)),
          );
        },
        loading: () => const Center(child: AppLoader()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal,
              vertical: AppSpacing.md,
            ),
            child: Text(
              'Failed to load movie: ${e.toString()}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ),
      ),
    );
  }
}

class _MovieDetailContent extends StatelessWidget {
  const _MovieDetailContent({
    required this.details,
    required this.movieId,
    required this.chewieController,
    this.expectingVideo = false,
    this.selectedHlsLabel,
    this.onOpenHlsQuality,
    this.onPaymentSuccess,
  });

  final MovieDetailsModel details;
  final String movieId;
  final ChewieController? chewieController;

  /// True while we load trailer (not purchased) or full stream (purchased).
  final bool expectingVideo;
  final String? selectedHlsLabel;
  final VoidCallback? onOpenHlsQuality;
  final VoidCallback? onPaymentSuccess;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Video + quality stay fixed above scroll — not covered by bottom button or scrolled away.
        _VideoSection(
          chewieController: chewieController,
          expectingVideo: expectingVideo,
          posterUrl: details.poster,
        ),
        if (chewieController != null &&
            onOpenHlsQuality != null &&
            selectedHlsLabel != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              12,
              AppSpacing.screenHorizontal,
              AppSpacing.xs,
            ),
            child: _HlsQualitySelectorBar(
              currentLabel: selectedHlsLabel!,
              onTap: onOpenHlsQuality!,
            ),
          ),
        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                50,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildInfoCard(),
                  const SizedBox(height: 16),
                  _buildDescriptionCard(),
                  _buildCastSection(),
                  const SizedBox(height: 20),
                  _SimilarMoviesSection(genre: _genreSlugForSimilar(details)),
                ],
              ),
            ),
          ),
        ),
        if (details.purchased != true &&
            details.streamVideo != null &&
            details.streamVideo!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.screenHorizontal,
              12,
              AppSpacing.screenHorizontal,
              AppSpacing.md,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (details.membership?.isExpired == true) ...[
                  const _JoinMembershipButton(),
                  const SizedBox(height: 12),
                ],
                _WatchFullMovieButton(
                  streamVideoUrl: details.streamVideo,
                  movieTitle: details.title,
                  movieId: movieId,
                  price: details.price,
                  onPaymentSuccess: onPaymentSuccess,
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Genre slug for similar movies: prefer genre_slugs[0], else first slug-like from genres. getMoviesByGenre expects slug (e.g. "action"), not Khmer name.
  static String? _genreSlugForSimilar(MovieDetailsModel details) {
    final slug = details.genreSlugs?.isNotEmpty == true
        ? details.genreSlugs!.first.trim().toLowerCase()
        : null;
    if (slug != null && slug.isNotEmpty) return slug;
    final genres = details.genres;
    if (genres == null || genres.isEmpty) return null;
    final slugLike = RegExp(r'^[a-z0-9\-]+$');
    for (final g in genres) {
      final s = g.trim().toLowerCase();
      if (s.isNotEmpty && slugLike.hasMatch(s)) return s;
    }
    return null;
  }

  /// Cast section: title "តួសម្តែង" (Cast in Khmer) + horizontal list of cast cards.
  Widget _buildCastSection() {
    final castList = details.cast;
    if (castList == null || castList.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Text(
          'តួសម្តែង',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 126,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: castList.length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (_, i) => CastCard(cast: castList[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoCard() {
    final yearStr =
        details.year?.trim().isNotEmpty == true ? details.year! : '—';
    final genreStr = (details.genres != null && details.genres!.isNotEmpty)
        ? details.genres!.first.trim()
        : '—';
    final priceStr = _formatPrice(details.price);
    const qualityStr = 'FHD';

    /// "Speak Khmer" in Khmer (audio / language label).
    const languageSpeakKhmer = 'និយាយខ្មែរ';
    final statusStr = details.isMembership == true
        ? 'សមាជិក'
        : 'រឿងទិញ'; // Membership vs Buy (Khmer)

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 0),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Section 1: title only
          Padding(
            padding: const EdgeInsets.all(10),
            child: Text(
              details.title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
                height: 1.5,
              ),
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0x1FFFFFFF)),
          // Section 2: thumbnail (left) + metadata (right)
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoCardThumbnail(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _buildTag(yearStr),
                          _buildTag(genreStr),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'ភាសា:',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _buildInfoPill(
                                label: languageSpeakKhmer,
                                backgroundColor: AppColors.navGold,
                                compact: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'តម្លៃ:',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _buildInfoPill(
                                label: priceStr,
                                backgroundColor: AppColors.navGold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'គុណភាព:',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          _buildInfoPill(
                            label: qualityStr,
                            backgroundColor: AppColors.success,
                            compact: true,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Text(
                            'ប្រភេទរឿង:',
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _buildInfoPill(
                                label: statusStr,
                                backgroundColor: details.isMembership == true
                                    ? AppColors.error
                                    : AppColors.success,
                                compact: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static String _formatPrice(dynamic price) {
    if (price == null) return '—';
    if (price is num)
      return '${price.toStringAsFixed(price is int ? 0 : 2)} ដុល្លារ';
    final s = price.toString().trim();
    return s.isEmpty ? '—' : '$s ដុល្លារ';
  }

  /// Poster thumb for info card (fixed width; portrait aspect).
  Widget _buildInfoCardThumbnail() {
    final url = details.poster?.trim();
    const thumbW = 100.0;
    const thumbH = 150.0; // ~2:3 poster
    return ClipRRect(
      borderRadius: BorderRadius.circular(5),
      child: SizedBox(
        width: thumbW,
        height: thumbH,
        child: url != null && url.isNotEmpty
            ? AppCachedCoverImage(
                imageUrl: url,
                width: thumbW,
                height: thumbH,
                fit: BoxFit.cover,
                memCacheWidth: 200,
                memCacheHeight: 300,
                errorIconSize: 38,
              )
            : ColoredBox(
                color: AppColors.surfaceVariant,
                child: Icon(
                  Icons.movie_outlined,
                  size: 42,
                  color: AppColors.textTertiary,
                ),
              ),
      ),
    );
  }

  /// Pill-shaped label (language / quality / price / status). [compact] is −2px text & inset vs default (price uses default).
  Widget _buildInfoPill({
    required String label,
    required Color backgroundColor,
    bool compact = false,
  }) {
    final h = compact ? 4.0 : 6.0;
    final v = compact ? 1.0 : 3.0;
    final fontSize = compact ? 10.0 : 12.0;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: h, vertical: v),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.bold,
        ),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildTag(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.navGold,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildDescriptionCard() {
    final text = details.excerpt ?? details.content ?? '';
    final plainText = text.replaceAll(RegExp(r'<[^>]*>'), '').trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Text(
        plainText.isEmpty ? 'No description.' : plainText,
        style: TextStyle(
          fontSize: 14,
          color: AppColors.textSecondary,
          height: 1.8,
          fontWeight: FontWeight.w300,
        ),
      ),
    );
  }
}

/// Similar movies section: one genre from current movie, getMoviesByGenre, horizontal list like home.
class _SimilarMoviesSection extends ConsumerWidget {
  const _SimilarMoviesSection({this.genre});

  final String? genre;

  static const String _titleKhmer = 'រឿងស្រដៀងគ្នា';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (genre == null || genre!.isEmpty) return const SizedBox.shrink();

    final moviesAsync = ref.watch(moviesByGenreProvider(genre!));

    return moviesAsync.when(
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _titleKhmer,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          const SizedBox(
            height: 180,
            child: Center(child: AppLoader()),
          ),
        ],
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (page) {
        if (page.movies.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _titleKhmer,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            PrecachingHorizontalMovieList(
              movies: page.movies,
              padding: EdgeInsets.zero,
            ),
          ],
        );
      },
    );
  }
}

/// Large tappable row below the video — easy to spot.
class _HlsQualitySelectorBar extends StatelessWidget {
  const _HlsQualitySelectorBar({
    required this.currentLabel,
    required this.onTap,
  });

  final String currentLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.screenHorizontal,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.navGold, width: 2),
            boxShadow: [
              BoxShadow(
                color: AppColors.navGold.withOpacity(0.12),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.navGold.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.high_quality,
                    color: AppColors.navGold, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'ជ្រើសរើសគុណភាពវីដេអូ',
                      style: GoogleFonts.hanuman(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'កំពុងចាក់ · $currentLabel   ·   1080 / 720 / 480',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.expand_more, color: AppColors.navGold, size: 32),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoSection extends StatelessWidget {
  const _VideoSection({
    this.chewieController,
    this.expectingVideo = false,
    this.posterUrl,
  });

  final ChewieController? chewieController;
  final bool expectingVideo;
  final String? posterUrl;

  @override
  Widget build(BuildContext context) {
    if (chewieController != null) {
      return AspectRatio(
        aspectRatio: chewieController!.videoPlayerController.value.aspectRatio,
        child: Chewie(controller: chewieController!),
      );
    }
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: expectingVideo ? _loadingPlaceholder() : _noTrailerPlaceholder(),
    );
  }

  Widget _loadingPlaceholder() {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppLoader(),
            SizedBox(height: 12),
            Text(
              'Loading video...',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noTrailerPlaceholder() {
    final url = posterUrl?.trim();
    if (url != null && url.isNotEmpty) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          final memW = (constraints.maxWidth * dpr).round().clamp(400, 1600);
          return AppCachedCoverImage(
            imageUrl: url,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            memCacheWidth: memW,
          );
        },
      );
    }
    return _fallbackPlaceholder();
  }

  Widget _fallbackPlaceholder() {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child:
            Icon(Icons.movie_outlined, size: 64, color: AppColors.textTertiary),
      ),
    );
  }
}

ButtonStyle _movieDetailCtaButtonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: AppColors.primary,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: GoogleFonts.hanuman(fontSize: 16, fontWeight: FontWeight.w600),
  );
}

ButtonStyle _joinMembershipButtonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: AppColors.error,
    foregroundColor: Colors.white,
    padding: const EdgeInsets.symmetric(vertical: 16),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    textStyle: GoogleFonts.hanuman(fontSize: 16, fontWeight: FontWeight.w600),
  );
}

/// Shown when movie-details API reports expired membership; navigates to membership plans.
class _JoinMembershipButton extends StatelessWidget {
  const _JoinMembershipButton();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: () => context.go(AppRoutes.membership),
        icon: const Icon(Icons.card_membership, size: 24),
        label: const Text('ចូលរួមសមាជិក'),
        style: _joinMembershipButtonStyle(),
      ),
    );
  }
}

/// Shown only when not purchased: opens payment flow. Purchased users watch in hero area (stream .m3u8).
class _WatchFullMovieButton extends StatelessWidget {
  const _WatchFullMovieButton({
    required this.streamVideoUrl,
    required this.movieTitle,
    required this.movieId,
    this.price,
    this.onPaymentSuccess,
  });

  final String? streamVideoUrl;
  final String movieTitle;
  final String movieId;
  final dynamic price;
  final VoidCallback? onPaymentSuccess;

  @override
  Widget build(BuildContext context) {
    final hasStream =
        streamVideoUrl != null && streamVideoUrl!.trim().isNotEmpty;

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: hasStream
            ? () {
                showDialog<void>(
                  context: context,
                  builder: (context) => _PaymentCardDialog(
                    title: movieTitle,
                    price: price,
                    movieId: movieId,
                    onClose: () => Navigator.of(context).pop(),
                    onPaymentSuccess: onPaymentSuccess,
                  ),
                );
              }
            : null,
        icon: const Icon(Icons.play_circle_filled, size: 24),
        label: const Text('មើលភាពយន្តពេញ'),
        style: _movieDetailCtaButtonStyle(),
      ),
    );
  }
}

/// Payment card dialog when purchased=false. Shows price, title, date, promo and pay buttons.
class _PaymentCardDialog extends StatefulWidget {
  const _PaymentCardDialog({
    required this.title,
    this.price,
    this.movieId,
    required this.onClose,
    this.onPaymentSuccess,
  });

  final String title;
  final dynamic price;
  final String? movieId;
  final VoidCallback onClose;
  final VoidCallback? onPaymentSuccess;

  @override
  State<_PaymentCardDialog> createState() => _PaymentCardDialogState();
}

class _PaymentCardDialogState extends State<_PaymentCardDialog> {
  static const Color _promoBorderColor = Color(0x33F49230);

  late dynamic _displayPrice;
  String? _appliedCouponCode;
  bool _couponInputMode = false;
  final TextEditingController _couponController = TextEditingController();
  bool _validatingCoupon = false;

  @override
  void initState() {
    super.initState();
    _displayPrice = widget.price;
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  static String _formatPrice(dynamic p) {
    if (p == null) return '—';
    if (p is num) return '${p.toStringAsFixed(p is int ? 0 : 2)} ដុល្លារ';
    final s = p.toString().trim();
    return s.isEmpty ? '—' : '$s ដុល្លារ';
  }

  static String _formatNow() {
    final now = DateTime.now();
    return '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
  }

  double _amountForApi(dynamic p) {
    if (p == null) return 0;
    if (p is num) return p.toDouble();
    final s = p.toString().replaceAll(',', '').trim();
    return double.tryParse(s) ?? 0;
  }

  bool _isTruthy(dynamic v) => v == true || v == 1 || v == '1';

  Future<void> _submitCoupon() async {
    final raw = _couponController.text.trim();
    final code = raw.toUpperCase();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ប្រើប្រូម៉ូសិន code'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final userId = await UserStorage.getUserId() ?? 0;
    final videoId = int.tryParse(widget.movieId ?? '', radix: 10) ?? 0;
    final amount = _amountForApi(_displayPrice);

    setState(() => _validatingCoupon = true);
    final api = ProviderScope.containerOf(context).read(apiClientProvider);
    final result = await api.post(
      'validateCoupon',
      body: <String, dynamic>{
        'coupon_code': code,
        'amount': amount,
        'user_id': userId,
        'video_id': videoId,
      },
    );
    if (!mounted) return;
    setState(() => _validatingCoupon = false);

    result.when(
      success: (data) {
        final ok = _isTruthy(data['success']);
        if (!ok) {
          final msg = data['message']?.toString() ?? 'កូដមិនត្រឹមត្រូវ';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
          );
          return;
        }

        final refresh = data['refresh'];
        final needRefresh = refresh == 1 || refresh == true || refresh == '1';

        if (needRefresh) {
          final msg = data['message']?.toString() ?? 'អាប់ដេតរួចរាល់';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
          );
          widget.onPaymentSuccess?.call();
          Navigator.of(context).pop();
          return;
        }

        final fa = data['final_amount'];
        if (fa != null) {
          if (fa is num) {
            _displayPrice = fa.toDouble();
          } else {
            final parsed = double.tryParse(fa.toString().replaceAll(',', ''));
            if (parsed != null) _displayPrice = parsed;
          }
        }
        final returnedCode = data['coupon_code']?.toString().trim();
        _appliedCouponCode = (returnedCode != null && returnedCode.isNotEmpty)
            ? returnedCode
            : code;
        _couponController.text = _appliedCouponCode!;

        setState(() {});

        final msg = data['message']?.toString() ?? 'អនុវត្តកូដរួចរាល់';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
        );
      },
      failure: (msg, _) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg.isNotEmpty ? msg : 'មានបញ្ហា'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final priceStr = _formatPrice(_displayPrice);
    final nowStr = _formatNow();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 360),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white.withOpacity(0.05)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.5),
              blurRadius: 30,
              offset: const Offset(0, 15),
            ),
          ],
        ),
        child: Stack(
          children: [
            Positioned(
              top: 16,
              right: 16,
              child: GestureDetector(
                onTap: widget.onClose,
                child: Icon(Icons.close,
                    color: Colors.white.withOpacity(0.7), size: 24),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  const Text(
                    'ទឹកប្រាក់ត្រូវទូទាត់',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    priceStr,
                    style: const TextStyle(
                      color: AppColors.navGold,
                      fontSize: 36,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 40),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.only(left: 12),
                        decoration: const BoxDecoration(
                          border: Border(
                            left: BorderSide(color: Colors.red, width: 4),
                          ),
                        ),
                        child: const Text(
                          'ប្រតិបត្តិការលម្អិត',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        widget.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'កាលបរិច្ឆេទ ៖',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                          Text(
                            nowStr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 40),
                  Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: _promoBorderColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _couponInputMode
                            ? Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    flex: 7,
                                    child: TextField(
                                      controller: _couponController,
                                      enabled: !_validatingCoupon,
                                      textCapitalization:
                                          TextCapitalization.characters,
                                      style: const TextStyle(
                                          color: Colors.white, fontSize: 15),
                                      decoration: InputDecoration(
                                        hintText: 'កូដប្រូម៉ូសិន',
                                        hintStyle: TextStyle(
                                            color: Colors.grey.shade500,
                                            fontSize: 13),
                                        filled: true,
                                        fillColor:
                                            Colors.black.withOpacity(0.25),
                                        border: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                              color: Colors.white
                                                  .withOpacity(0.12)),
                                        ),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: BorderSide(
                                              color: Colors.white
                                                  .withOpacity(0.12)),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                          borderSide: const BorderSide(
                                              color: AppColors.navGold,
                                              width: 1.5),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 14),
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    flex: 3,
                                    child: SizedBox(
                                      height: 48,
                                      child: ElevatedButton(
                                        onPressed: _validatingCoupon
                                            ? null
                                            : _submitCoupon,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.navGold,
                                          foregroundColor: Colors.black87,
                                          elevation: 0,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 4),
                                          minimumSize: Size.zero,
                                          tapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                        ),
                                        child: _validatingCoupon
                                            ? const SizedBox(
                                                height: 20,
                                                width: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  color: Colors.black54,
                                                ),
                                              )
                                            : FittedBox(
                                                fit: BoxFit.scaleDown,
                                                child: Text(
                                                  'ផ្ទៀងផ្ទាត់',
                                                  maxLines: 1,
                                                  style: GoogleFonts.hanuman(
                                                    fontSize: 14,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                ),
                                              ),
                                      ),
                                    ),
                                  ),
                                ],
                              )
                            : Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  onTap: () =>
                                      setState(() => _couponInputMode = true),
                                  borderRadius: BorderRadius.circular(6),
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Center(
                                      child: Text(
                                        'ប្រើប្រូម៉ូសិន code',
                                        style: TextStyle(
                                            color: Colors.grey, fontSize: 14),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                      ),
                      const SizedBox(height: 16),
                      GestureDetector(
                        onTap: () {
                          if (kDebugMode) {
                            debugPrint(
                                '========== BAKONG INFO (ទូទាត់សាច់ប្រាក់ tap) ==========');
                            debugPrint(
                                'accountId (bakong_account_id): "${BakongConfig.bakongAccountId}"');
                            debugPrint(
                                'merchantName: "${BakongConfig.merchantName}"');
                            debugPrint(
                                'price (this payment): $_displayPrice | title: ${widget.title}');
                            debugPrint('coupon: $_appliedCouponCode');
                            debugPrint(
                                '========================================================');
                          }
                          Navigator.of(context).pop();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              fullscreenDialog: true,
                              builder: (context) => KHQRPaymentScreen(
                                price: _displayPrice,
                                movieId: widget.movieId,
                                couponCode: _appliedCouponCode,
                                onClose: () => Navigator.of(context).pop(),
                                onPaymentSuccess: widget.onPaymentSuccess,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Center(
                            child: Text(
                              'ទូទាត់សាច់ប្រាក់',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Full-screen video player that streams from [streamUrl] (stream_video).
class _FullScreenMoviePlayer extends StatefulWidget {
  const _FullScreenMoviePlayer({
    required this.streamUrl,
    required this.title,
  });

  final String streamUrl;
  final String title;

  @override
  State<_FullScreenMoviePlayer> createState() => _FullScreenMoviePlayerState();
}

class _FullScreenMoviePlayerState extends State<_FullScreenMoviePlayer> {
  VideoPlayerController? _controller;
  ChewieController? _chewieController;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _controller?.dispose();
    super.dispose();
  }

  void _initPlayer() {
    final secureUrl = buildSecureUrl(widget.streamUrl);
    final uri = Uri.parse(secureUrl);
    final isHls = secureUrl.toLowerCase().contains('.m3u8');
    _controller = VideoPlayerController.networkUrl(
      uri,
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
      formatHint: isHls ? VideoFormat.hls : null,
      httpHeaders: _kHlsHeaders,
    )..initialize().then((_) {
        if (!mounted) return;
        _chewieController?.dispose();
        if (_controller != null) {
          _chewieController = ChewieController(
            videoPlayerController: _controller!,
            autoPlay: true,
            looping: false,
            aspectRatio: _controller!.value.aspectRatio,
            showControls: true,
            fullScreenByDefault: true,
          );
        }
        setState(() => _error = null);
      }).catchError((Object err, StackTrace? st) {
        debugPrint('[FullScreenPlayer] Init failed: $err');
        if (mounted) setState(() => _error = err.toString());
      });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
          child: IconButton(
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            alignment: Alignment.centerLeft,
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        title: Text(
          widget.title,
          style: GoogleFonts.hanuman(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.white54, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            )
          : _chewieController != null
              ? Center(
                  child: AspectRatio(
                    aspectRatio: _chewieController!
                        .videoPlayerController.value.aspectRatio,
                    child: Chewie(controller: _chewieController!),
                  ),
                )
              : const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppLoader(),
                      SizedBox(height: 16),
                      Text(
                        'Loading...',
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                ),
    );
  }
}
