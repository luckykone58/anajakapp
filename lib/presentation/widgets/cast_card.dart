import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../data/models/movie_details_model.dart';
import '../routing/app_router.dart';
import 'app_cached_cover_image.dart';

/// Cast member card: image on top, name below. ~50% size of movie poster card. Tappable → Cast Details.
class CastCard extends StatelessWidget {
  const CastCard({super.key, required this.cast});

  final CastMember cast;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final memW = (72 * dpr).round().clamp(120, 600);
    const cardBorderColor = Color(0xFF733d3d);
    const cardGradientEnd = Color(0xFF671302);
    const cardWidth = 72.0;
    const imageHeight = 88.0;
    const nameHeight = 28.0;

    return GestureDetector(
      onTap: () =>
          context.push(AppRoutes.castDetailsPath(cast.slug, cast.name)),
      child: SizedBox(
        width: cardWidth,
        height: imageHeight + 6 + nameHeight,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: cardWidth,
              height: imageHeight,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: cardBorderColor, width: 1),
                gradient: const LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xFF000000), cardGradientEnd],
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: cast.image != null && cast.image!.isNotEmpty
                    ? AppCachedCoverImage(
                        imageUrl: cast.image!,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        memCacheWidth: memW,
                        errorIconSize: 32,
                      )
                    : _placeholder(),
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: nameHeight,
              child: Text(
                cast.name,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: AppColors.surface,
      child: const Center(
        child:
            Icon(Icons.person_outline, size: 32, color: AppColors.textTertiary),
      ),
    );
  }
}
