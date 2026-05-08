import 'purchased_data_model.dart';

/// Root JSON from GET `userPurchased`.
///
/// ```json
/// {
///   "success": 1,
///   "data": {
///     "movies": [
///       {
///         "id": "1",
///         "post_title": "Movie A",
///         "purchase_date": "2025-01-01",
///         "amount": 1.99,
///         "remarks": "optional"
///       }
///     ],
///     "membership": [
///       {
///         "id": "10",
///         "title": "Premium",
///         "purchase_date": "2025-02-01",
///         "amount": 9.99,
///         "remarks": ""
///       }
///     ]
///   }
/// }
/// ```
class PurchasedResponse {
  const PurchasedResponse({
    required this.success,
    required this.data,
    this.message,
  });

  final bool success;
  final PurchasedData data;
  final String? message;

  factory PurchasedResponse.fromJson(Map<String, dynamic> json) {
    final s = json['success'];
    final ok = s == 1 || s == true || s == '1';
    final raw = json['data'];
    final data = raw is Map<String, dynamic>
        ? PurchasedData.fromJson(raw)
        : const PurchasedData();
    return PurchasedResponse(
      success: ok,
      data: data,
      message: json['message'] as String?,
    );
  }
}
