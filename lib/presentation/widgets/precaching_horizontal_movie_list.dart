import 'package:flutter/material.dart';

import '../../core/cache/app_image_preload.dart';
import '../../core/theme/app_spacing.dart';
import '../../data/models/movie_model.dart';
import 'movie_poster_card.dart';

/// Horizontal [MoviePosterCard] row: lazy [ListView.builder] + precache next ~8 posters on scroll.
class PrecachingHorizontalMovieList extends StatefulWidget {
  const PrecachingHorizontalMovieList({
    super.key,
    required this.movies,
    this.padding =
        const EdgeInsets.symmetric(horizontal: AppSpacing.screenHorizontal),
    this.cardWidth = AppSpacing.moviePosterHomeCardWidth,
    this.cardRightMargin = 10,
    this.height = AppSpacing.moviePosterCellHeight,
  });

  final List<MovieModel> movies;
  final EdgeInsetsGeometry padding;
  final double cardWidth;
  final double cardRightMargin;
  final double height;

  @override
  State<PrecachingHorizontalMovieList> createState() =>
      _PrecachingHorizontalMovieListState();
}

class _PrecachingHorizontalMovieListState
    extends State<PrecachingHorizontalMovieList> {
  late final ScrollController _scrollController;
  int _lastPrecacheFrom = -1;

  double get _itemExtent => widget.cardWidth + widget.cardRightMargin;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheAhead());
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  int get _firstVisibleIndex {
    if (!_scrollController.hasClients || widget.movies.isEmpty) return 0;
    final maxIdx = widget.movies.length - 1;
    final raw = (_scrollController.offset / _itemExtent).floor();
    if (raw < 0) return 0;
    if (raw > maxIdx) return maxIdx;
    return raw;
  }

  void _onScroll() => _precacheAhead();

  void _precacheAhead() {
    if (!mounted) return;
    final idx = _firstVisibleIndex;
    if (idx == _lastPrecacheFrom) return;
    _lastPrecacheFrom = idx;
    precacheMoviePostersAhead(context, widget.movies, idx);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: widget.height,
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: widget.padding,
        itemCount: widget.movies.length,
        itemBuilder: (context, index) {
          return Container(
            width: widget.cardWidth,
            margin: EdgeInsets.only(right: widget.cardRightMargin),
            child: MoviePosterCard(movie: widget.movies[index]),
          );
        },
      ),
    );
  }
}
