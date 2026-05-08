import 'membership_model.dart';

/// User model for auth and profile. Matches userAccount API user_info shape.
class UserModel {
  const UserModel({
    required this.id,
    required this.email,
    this.displayName,
    this.username,
    this.totalPurchasedVideos,
    this.totalPurchasedAmount,
    this.membership,
  });

  final String id;
  final String email;
  final String? displayName;
  final String? username;

  /// From API total_purchased_videos.
  final int? totalPurchasedVideos;

  /// From API total_purchased_amount.
  final num? totalPurchasedAmount;

  /// From API membership (plan_id, plan_name, expiry, is_expired).
  final MembershipModel? membership;

  /// Parses from user object or wrapper { user: {...} } / { user_info: {...} }.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    final data = json['user'] is Map<String, dynamic>
        ? json['user'] as Map<String, dynamic>
        : (json['user_info'] is Map<String, dynamic>
            ? json['user_info'] as Map<String, dynamic>
            : json);
    final totalVideosRaw = data['total_purchased_videos'];
    final totalVideos = totalVideosRaw is int
        ? totalVideosRaw
        : (totalVideosRaw is String ? int.tryParse(totalVideosRaw) : null);
    final totalAmountRaw = data['total_purchased_amount'];
    final totalAmount = totalAmountRaw is num
        ? totalAmountRaw
        : (totalAmountRaw is String ? num.tryParse(totalAmountRaw) : null);
    final membershipJson = data['membership'];
    final membership = membershipJson is Map<String, dynamic>
        ? MembershipModel.fromJson(membershipJson)
        : null;
    final rawName = data['name'] ?? data['display_name'];
    final rawUsername = data['username'];
    return UserModel(
      id: data['id'] as String? ?? data['user_id']?.toString() ?? '',
      email: (data['email']?.toString() ?? '').trim(),
      displayName: rawName != null ? rawName.toString().trim() : null,
      username: rawUsername != null ? rawUsername.toString().trim() : null,
      totalPurchasedVideos: totalVideos,
      totalPurchasedAmount: totalAmount,
      membership: membership,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'name': displayName,
        'display_name': displayName,
        'username': username,
        if (totalPurchasedVideos != null)
          'total_purchased_videos': totalPurchasedVideos,
        if (totalPurchasedAmount != null)
          'total_purchased_amount': totalPurchasedAmount,
        if (membership != null) 'membership': membership!.toJson(),
      };
}
