import 'purchased_json_utils.dart';

/// Single membership purchase row from GET `userPurchased` → `data.membership[]`.
class PurchasedMembership {
  const PurchasedMembership({
    required this.id,
    required this.title,
    this.purchaseDate,
    this.amount,
    this.remarks,
  });

  final String id;
  final String title;
  final String? purchaseDate;
  final double? amount;
  final String? remarks;

  factory PurchasedMembership.fromJson(Map<String, dynamic> json) {
    final titleRaw = purchasedStringFrom(
      json['title'] ??
          json['plan_name'] ??
          json['post_title'] ??
          json['name'],
    );
    return PurchasedMembership(
      id: purchasedStringFrom(
            json['id'] ?? json['plan_id'] ?? json['membership_id'],
          ) ??
          '—',
      title: titleRaw ?? 'Membership',
      purchaseDate: purchasedStringFrom(
        json['purchase_date'] ?? json['purchased_at'] ?? json['date'],
      ),
      amount: purchasedAmountFrom(
        json['amount'] ?? json['price'] ?? json['total'],
      ),
      remarks: purchasedStringFrom(
        json['remarks'] ?? json['note'] ?? json['comment'],
      ),
    );
  }
}
