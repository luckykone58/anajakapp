import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/movie_model.dart';
import '../routing/app_router.dart';
import 'app_cached_cover_image.dart';

/// Khmer labels for access type (below title).
const String _kMovieTypeBuyKhmer = 'រឿងទិញ';
const String _kMovieTypeMembershipKhmer = 'សមាជិក';

const Color _kYearOnGold = Color(0xFF1A0800);

const double _kMetaPillRadius = 5;

/// Movie card: full-bleed poster, single-line title (ellipsis), then row [year] | [buy/membership Khmer].
/// Fills parent (horizontal list, grid cell, etc.).
class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({super.key, required this.movie});

  final MovieModel movie;

  @override
  Widget build(BuildContext context) {
    final posterUrl = movie.posterUrl ?? '';
    const cardBorderColor = Color(0xFF733d3d);
    const cardGradientEnd = Color(0xFF671302);

    final typeKhmer = (movie.isMembership ?? false)
        ? _kMovieTypeMembershipKhmer
        : _kMovieTypeBuyKhmer;

    return LayoutBuilder(
      builder: (context, constraints) {
        final dpr = MediaQuery.devicePixelRatioOf(context);
        final layoutW =
            constraints.maxWidth.isFinite && constraints.maxWidth > 0
                ? constraints.maxWidth
                : 130.0;
        final memCacheW = (layoutW * dpr).round().clamp(200, 900);
        final memCacheH = (memCacheW * 1.5).round();

        return GestureDetector(
          onTap: () => context.push(AppRoutes.movieDetailsPath(movie.id)),
          child: Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: cardBorderColor, width: 1),
              gradient: const LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Color(0xFF000000), cardGradientEnd],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(7),
                    child: posterUrl.isEmpty
                        ? ColoredBox(
                            color: AppColors.surface,
                            child: Center(
                              child: Icon(
                                Icons.movie_outlined,
                                size: 40,
                                color: AppColors.textTertiary
                                    .withValues(alpha: 0.8),
                              ),
                            ),
                          )
                        : AppCachedCoverImage(
                            imageUrl: posterUrl,
                            fit: BoxFit.cover,
                            alignment: Alignment.topCenter,
                            width: double.infinity,
                            height: double.infinity,
                            memCacheWidth: memCacheW,
                            memCacheHeight: memCacheH,
                            errorIconSize: 36,
                          ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  movie.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.hanuman(
                    color: AppColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.navGold,
                            borderRadius:
                                BorderRadius.circular(_kMetaPillRadius),
                          ),
                          child: Text(
                            movie.releaseYear ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.hanuman(
                              color: _kYearOnGold,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: (movie.isMembership ?? false)
                            ? AppColors.error
                            : AppColors.success,
                        borderRadius: BorderRadius.circular(_kMetaPillRadius),
                      ),
                      child: Text(
                        typeKhmer,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.hanuman(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
