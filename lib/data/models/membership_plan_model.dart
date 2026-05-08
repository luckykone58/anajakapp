/// Plan offering from getMemberships API (post_type: membership_plan).
class MembershipPlanModel {
  const MembershipPlanModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.duration,
    required this.term,
  });

  final int id;
  final String title;
  final double amount;
  final int duration;

  /// e.g. "30 ថ្ងៃ"
  final String term;

  factory MembershipPlanModel.fromJson(Map<String, dynamic> json) {
    final amountRaw = json['amount'];
    final amount = amountRaw is num
        ? amountRaw.toDouble()
        : (double.tryParse(json['amount']?.toString() ?? '') ?? 0.0);
    return MembershipPlanModel(
      id: json['id'] is int
          ? json['id'] as int
          : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      title: json['title']?.toString() ?? '',
      amount: amount,
      duration: json['duration'] is int
          ? json['duration'] as int
          : int.tryParse(json['duration']?.toString() ?? '0') ?? 0,
      term: json['term']?.toString() ?? '',
    );
  }
}
