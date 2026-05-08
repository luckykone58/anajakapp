import 'purchased_json_utils.dart';

/// Single purchased movie row from GET `userPurchased` → `data.movies[]`.
class PurchasedMovie {
  const PurchasedMovie({
    required this.id,
    required this.postTitle,
    this.purchaseDate,
    this.amount,
    this.remarks,
  });

  final String id;
  final String postTitle;
  final String? purchaseDate;
  final double? amount;
  final String? remarks;

  factory PurchasedMovie.fromJson(Map<String, dynamic> json) {
    return PurchasedMovie(
      id: purchasedStringFrom(
            json['id'] ?? json['video_id'] ?? json['post_id'],
          ) ??
          '—',
      postTitle: purchasedStringFrom(
            json['post_title'] ?? json['title'] ?? json['name'],
          ) ??
          '—',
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
