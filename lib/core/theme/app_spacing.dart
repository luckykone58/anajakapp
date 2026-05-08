/// 8px grid spacing — use these instead of magic numbers in layout.
abstract final class AppSpacing {
  AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 16;
  static const double md = 24;
  static const double lg = 32;
  static const double xl = 48;

  /// Standard **symmetric** horizontal inset for screen edges: scaffolds, [AppTopBar],
  /// [AppBackBar], scroll content, grids, and section padding. Keeps L/R aligned (8px grid: 2.5×8).
  static const double screenHorizontal = 20;

  /// Symmetric outer inset for [BottomAppBar] (narrow bar padding; avoids L/R imbalance).
  static const double navBarOuterHorizontal = xs;

  /// Space below status bar / safe area before [AppTopBar] row (Promotion, logo, notifications, account).
  static const double homeTopBarTop = 10;

  /// Bottom inset under [AppTopBar] on Home (0 = carousel flush under bar; SafeArea still clears notch).
  static const double homeTopBarBottom = 0;

  /// Horizontal inset for the home hero carousel only (tighter than [screenHorizontal]).
  static const double homeCarouselHorizontalInset = 4;

  /// Layout slot for [AppTopBar] row (unchanged bar height / carousel offset).
  static const double homeTopBarLogoSize = 101;

  /// Logo **drawn** height in [AppTopBar] — aligns with ~70px icon+column block.
  static const double homeTopBarLogoDisplayHeight = 70;

  /// Vertical extent of [AppTopBar] content: top inset + logo row + bottom inset.
  static const double homeTopBarIntrinsicHeight =
      homeTopBarTop + homeTopBarLogoSize + homeTopBarBottom;

  /// Top / bottom padding inside home [SingleChildScrollView] for balanced rhythm.
  static const double homeScrollVertical = sm;

  /// Clears bottom nav + FAB; with [homeScrollVertical] bottom padding → same rhythm as before (~72).
  static const double homeNavClearance = 56;

  /// Visual pull-up of hero carousel toward [AppTopBar] ([Transform.translate] Y).
  static const double homeCarouselPullUp = 45;

  /// Tighten vertical gap between carousel block and genre rails (cumulative pull-up).
  static const double homeGenresPullUp = 31;

  /// Genre header row: gap between title and chevron.
  static const double genreHeaderChevronGap = xs;

  /// Tappable trailing icon width for symmetric header alignment.
  static const double genreHeaderTrailingWidth = 24;

  /// Vertical size for [MoviePosterCard] rows: full poster + single-line title + year/type (horizontal lists + home rails).
  static const double moviePosterCellHeight = 292;

  /// Home genre rails: [PrecachingHorizontalMovieList] default width per poster.
  static const double moviePosterHomeCardWidth = 135;

  /// Grids (movies, search, your movies, membership movies): 2 cards per row.
  static const int moviePosterGridCrossAxisCount = 2;

  /// Grid spacing for poster grids.
  static const double moviePosterGridSpacing = 10;

  /// Taller cells for the 2-column grid layout (keep in sync with [moviePosterCellHeight]).
  static const double moviePosterGridCellHeight = 292;
}
