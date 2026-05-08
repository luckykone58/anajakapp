import '../../data/models/bakong_settings.dart';

/// Bakong KHQR configuration aligned with WordPress/JS implementation.
/// Defaults can be overridden at runtime via [setFrom] when getBakong API returns.
class BakongConfig {
  BakongConfig._();

  /// Bakong account ID (clean, e.g. from PHP bakong_id_clean).
  static String bakongAccountId = 'youraccount@aclb';

  /// Bakong Merchant ID (KHQR Merchant flow).
  static String bakongMerchantId = '168168168';

  /// Merchant name (clean, ASCII).
  static String merchantName = 'AnajakHD';

  /// Merchant city (uppercase, e.g. PHNOMPENH).
  static String merchantCity = 'PHNOMPENH';

  /// Merchant phone (clean digits).
  static String mobileNumber = '';

  /// Acquiring bank name/code (clean).
  static String acquiringBank = '';

  /// Store label (e.g. AnajakHD).
  static String storeLabel = 'AnajakHD';

  /// Terminal label (e.g. AnajakHD).
  static String terminalLabel = 'AnajakHD';

  /// Purpose of transaction (e.g. local).
  static String purposeOfTransaction = 'local';

  /// Language preference (e.g. en).
  static String languagePreference = 'en';

  /// Merchant name in alternate language (e.g. Khmer name from PHP bakong_name).
  static String merchantNameAlternateLanguage = 'AnajakHD';

  /// Merchant city in alternate language.
  static String merchantCityAlternateLanguage = 'Phnom Penh';

  /// Updates config from getBakong API response. Call after fetching [BakongSettings].
  static void setFrom(BakongSettings settings) {
    if (settings.bakongAccountId.isNotEmpty)
      bakongAccountId = settings.bakongAccountId;
    if (settings.bakongName.isNotEmpty) {
      merchantName = settings.bakongName;
      merchantNameAlternateLanguage = settings.bakongName;
    }
    if (settings.bakongPhone.isNotEmpty) mobileNumber = settings.bakongPhone;
    if (settings.bankName.isNotEmpty) acquiringBank = settings.bankName;
  }
}
