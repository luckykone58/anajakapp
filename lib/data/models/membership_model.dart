/// Membership/plan from API. When plan_id is present user has an active plan.
///
/// [membershipHasActivePlan] matches backend rules: `plan_id` > 0 and not `is_expired`.
bool membershipHasActivePlan(MembershipModel? m) {
  if (m == null) return false;
  final id = int.tryParse(m.planId ?? '') ?? 0;
  if (id <= 0) return false;
  if (m.isExpired == true) return false;
  return true;
}

class MembershipModel {
  const MembershipModel({
    this.planId,
    this.planName,
    this.expiry,
    this.isExpired,
  });

  final String? planId;
  final String? planName;
  final String? expiry;
  final bool? isExpired;

  factory MembershipModel.fromJson(Map<String, dynamic> json) {
    return MembershipModel(
      planId: json['plan_id']?.toString(),
      planName: json['plan_name'] as String?,
      expiry: json['expiry']?.toString(),
      isExpired: json['is_expired'] == true || json['is_expired'] == 1,
    );
  }

  Map<String, dynamic> toJson() => {
        if (planId != null) 'plan_id': planId,
        if (planName != null) 'plan_name': planName,
        if (expiry != null) 'expiry': expiry,
        if (isExpired != null) 'is_expired': isExpired,
      };
}
