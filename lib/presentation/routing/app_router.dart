import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/app_providers.dart';
import '../screens/welcome/welcome_screen.dart';
import '../screens/home/home_screen.dart';
import '../screens/movies/movies_screen.dart';
import '../screens/search/search_screen.dart';
import '../screens/your_movies/your_movies_screen.dart';
import '../screens/account/account_screen.dart';
import '../screens/login/login_screen.dart';
import '../screens/signup/signup_screen.dart';
import '../screens/movie_details/movie_details_screen.dart';
import '../screens/cast_details/cast_details_screen.dart';
import '../screens/privacy_policy/privacy_policy_screen.dart';
import '../screens/terms/terms_screen.dart';
import '../screens/gifts/gifts_screen.dart';
import '../screens/notifications/notifications_screen.dart';
import '../screens/purchased/purchased_screen.dart';
import '../screens/purchased/purchased_membership_screen.dart';
import '../screens/connection_error/connection_error_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../screens/change_password/change_password_screen.dart';
import '../screens/your_account/your_account_screen.dart';
import '../screens/membership/membership_screen.dart';
import '../screens/membership_movies/membership_movies_screen.dart';
import '../screens/splash/splash_screen.dart';

/// Route names for type-safe navigation and deep links.
class AppRoutes {
  AppRoutes._();

  static const String welcome = '/';
  static const String home = '/home';
  static const String movies = '/movies';
  static const String search = '/search';
  static const String yourMovies = '/your-movies';
  static const String account = '/account';
  static const String login = '/login';
  static const String signup = '/signup';
  static const String movieDetails = '/movie/:id';
  static const String privacyPolicy = '/privacy-policy';
  static const String terms = '/terms';
  static const String gifts = '/gifts';
  static const String notifications = '/notifications';
  static const String purchased = '/purchased';
  static const String purchasedMembership = '/purchased-membership';
  static const String connectionError = '/connection-error';
  static const String settings = '/settings';
  static const String changePassword = '/change-password';
  static const String yourAccount = '/your-account';
  static const String membership = '/membership';
  static const String membershipMovies = '/membership-movies';
  static const String splash = '/splash';

  static String movieDetailsPath(String id) => '/movie/$id';

  /// Path to movies screen filtered by genre; title is the section title for the app bar.
  static String moviesByGenrePath(String genre, String sectionTitle) {
    return '${AppRoutes.movies}?genre=${Uri.encodeComponent(genre)}&title=${Uri.encodeComponent(sectionTitle)}';
  }

  static const String castDetails = '/cast/:slug';

  /// Cast details screen: slug for API getMoviesByCast, name for app bar title.
  static String castDetailsPath(String slug, String castName) {
    return '/cast/${Uri.encodeComponent(slug)}?name=${Uri.encodeComponent(castName)}';
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  // Must use [ref.read]: [watch] would rebuild this provider on every auth change and create a
  // new [GoRouter], which breaks navigation (e.g. after Google Sign-In: "handler for route is invalid").
  // [refreshListenable] already re-runs [redirect] when auth updates.
  final authNotifier = ref.read(authStateNotifierProvider);
  return GoRouter(
    // Start at splash; SplashScreen will route to welcome/home based on auth.
    initialLocation: AppRoutes.splash,
    debugLogDiagnostics: true,
    refreshListenable: authNotifier,
    redirect: (context, state) {
      final isLoggedIn = authNotifier.isLoggedIn;
      final isWelcome = state.matchedLocation == AppRoutes.welcome;
      final isAuthPage = state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.signup;
      final isProtected = !isWelcome &&
          !isAuthPage &&
          state.matchedLocation != AppRoutes.privacyPolicy &&
          state.matchedLocation != AppRoutes.terms &&
          state.matchedLocation != AppRoutes.gifts &&
          state.matchedLocation != AppRoutes.notifications &&
          state.matchedLocation != AppRoutes.purchased &&
          state.matchedLocation != AppRoutes.purchasedMembership &&
          state.matchedLocation != AppRoutes.connectionError &&
          state.matchedLocation != AppRoutes.settings &&
          state.matchedLocation != AppRoutes.changePassword &&
          state.matchedLocation != AppRoutes.yourAccount &&
          state.matchedLocation != AppRoutes.membership &&
          state.matchedLocation != AppRoutes.membershipMovies &&
          state.matchedLocation != AppRoutes.splash &&
          state.matchedLocation != AppRoutes.home &&
          state.matchedLocation != AppRoutes.movies &&
          state.matchedLocation != AppRoutes.search &&
          !state.matchedLocation.startsWith('/cast/');

      if (isWelcome && isLoggedIn == true) return AppRoutes.home;
      if (isProtected && isLoggedIn != true) return AppRoutes.login;
      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.welcome,
        builder: (_, __) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (_, __) => const SignupScreen(),
      ),
      GoRoute(
        path: AppRoutes.privacyPolicy,
        builder: (_, __) => const PrivacyPolicyScreen(),
      ),
      GoRoute(
        path: AppRoutes.terms,
        builder: (_, __) => const TermsOfServiceScreen(),
      ),
      GoRoute(
        path: AppRoutes.gifts,
        builder: (_, __) => const GiftsScreen(),
      ),
      GoRoute(
        path: AppRoutes.notifications,
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: AppRoutes.purchased,
        builder: (_, __) => const PurchasedScreen(),
      ),
      GoRoute(
        path: AppRoutes.purchasedMembership,
        builder: (_, __) => const PurchasedMembershipScreen(),
      ),
      GoRoute(
        path: AppRoutes.connectionError,
        builder: (_, __) => const NoInternetScreen(),
      ),
      GoRoute(
        path: AppRoutes.splash,
        builder: (_, __) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, __) => const HomeScreen(),
      ),
      GoRoute(
        path: AppRoutes.movies,
        builder: (_, state) {
          final genre = state.uri.queryParameters['genre'];
          final title = state.uri.queryParameters['title'];
          return MoviesScreen(genre: genre, sectionTitle: title);
        },
      ),
      GoRoute(
        path: AppRoutes.search,
        builder: (_, __) => const SearchScreen(),
      ),
      GoRoute(
        path: AppRoutes.yourMovies,
        builder: (_, __) => const YourMoviesScreen(),
      ),
      GoRoute(
        path: AppRoutes.account,
        builder: (_, __) => const AccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (_, __) => const SettingsScreen(),
      ),
      GoRoute(
        path: AppRoutes.changePassword,
        builder: (_, __) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: AppRoutes.yourAccount,
        builder: (_, __) => const YourAccountScreen(),
      ),
      GoRoute(
        path: AppRoutes.membership,
        builder: (_, __) => const MembershipScreen(),
      ),
      GoRoute(
        path: AppRoutes.membershipMovies,
        builder: (_, __) => const MembershipMoviesScreen(),
      ),
      GoRoute(
        path: '/movie/:id',
        builder: (_, state) {
          final id = state.pathParameters['id'] ?? '';
          return MovieDetailsScreen(movieId: id);
        },
      ),
      GoRoute(
        path: '/cast/:slug',
        builder: (_, state) {
          final slug = state.pathParameters['slug'] ?? '';
          final name = state.uri.queryParameters['name'] ?? slug;
          return CastDetailsScreen(castSlug: slug, castName: name);
        },
      ),
    ],
  );
});
