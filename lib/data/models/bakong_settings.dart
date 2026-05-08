/// Bakong/payment settings from getBakong API.
class BakongSettings {
  const BakongSettings({
    this.bakongName = '',
    this.bakongAccountId = '',
    this.bakongPhone = '',
    this.bankName = '',
    this.bakongToken = '',
  });

  final String bakongName;
  final String bakongAccountId;
  final String bakongPhone;
  final String bankName;
  final String bakongToken;

  factory BakongSettings.fromJson(Map<String, dynamic> json) {
    return BakongSettings(
      bakongName: json['bakong_name'] as String? ?? '',
      bakongAccountId: json['bakong_account_id'] as String? ?? '',
      bakongPhone: json['bakong_phone'] as String? ?? '',
      bankName: json['bank_name'] as String? ?? '',
      bakongToken: json['bakong_token'] as String? ?? '',
    );
  }
}
