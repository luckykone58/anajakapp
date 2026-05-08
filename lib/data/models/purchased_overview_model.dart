import 'purchased_membership_model.dart';
import 'purchased_movie_model.dart';
import 'purchased_pagination_model.dart';

class PurchasedOverview {
  const PurchasedOverview({
    required this.movies,
    required this.memberships,
    required this.moviesPagination,
    required this.membershipPagination,
  });

  final List<PurchasedMovie> movies;
  final List<PurchasedMembership> memberships;
  final PurchasedPagination moviesPagination;
  final PurchasedPagination membershipPagination;
}
