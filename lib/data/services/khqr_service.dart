import 'package:flutter/foundation.dart';
import 'package:khqrcode/khqrcode.dart';

import '../../core/config/bakong_config.dart';

/// Result of KHQR generation: qr payload string and md5 hash.
class KHQRResult {
  const KHQRResult({required this.qr, this.md5 = ''});
  final String qr;
  final String md5;
}

/// Bakong KHQR via khqrcode — **Merchant** QR. Generate, decode, verify. USD & KHR.
class KHQRService {
  static final BakongKHQR _bakongKhqr = BakongKHQR();

  /// Generate Merchant KHQR. Uses [BakongConfig] for defaults; [amount], [currency] override.
  static Future<KHQRResult> generateQR({
    String? accountId,
    String? merchantName,
    String? merchantCity,
    String? merchantId,
    String? accountInformation,
    String? acquiringBank,
    String? currency,
    num? amount,
    int? expirationMinutes,
  }) async {
    final bakongAccountId = accountId ?? BakongConfig.bakongAccountId;
    final name = merchantName ?? BakongConfig.merchantName;
    final merchantIdValue = merchantId ?? BakongConfig.bakongMerchantId;
    final cityRaw = merchantCity ?? BakongConfig.merchantCityAlternateLanguage;
    final city = cityRaw.trim().isEmpty ? 'Phnom Penh' : cityRaw.trim();
    final accountInfo = accountInformation ?? BakongConfig.mobileNumber;
    final bank = acquiringBank ?? BakongConfig.acquiringBank;
    final currKey = (currency ?? 'USD').toLowerCase();
    final curr =
        KHQRDataConst.currency[currKey] ?? KHQRDataConst.currency['usd']!;
    final amt = amount != null ? amount.toDouble() : 1.0;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    // +60 minutes (same as now + 60 * 60 * 1000 in ms)
    final expirationTimestamp = nowMs + (60 * 60 * 1000);
    final billNumber = nowMs.toString();

    if (kDebugMode) {
      debugPrint('-------- KHQR generateMerchant --------');
      debugPrint(
          'bakongAccountId: $bakongAccountId | merchantId: $merchantIdValue | merchantName: $name');
      debugPrint(
          'amount: $amt | billNumber: $billNumber | expirationTimestamp: $expirationTimestamp');
      debugPrint('---------------------------------------');
    }

    final merchantInfo = MerchantInfo(
      bakongAccountId: bakongAccountId,
      merchantName: name,
      merchantCity: city,
      merchantId: merchantIdValue,
      acquiringBankName: bank.isEmpty ? 'YOUR BANK' : bank,
      accountInformation: accountInfo.isEmpty ? null : accountInfo,
      currency: curr,
      amount: amt,
      billNumber: billNumber,
      storeLabel: BakongConfig.storeLabel,
      terminalLabel: BakongConfig.terminalLabel,
      mobileNumber: accountInfo.isEmpty ? null : accountInfo,
      purposeOfTransaction: BakongConfig.purposeOfTransaction,
      languagePreference: BakongConfig.languagePreference,
      merchantNameAlternateLanguage: BakongConfig.merchantNameAlternateLanguage,
      merchantCityAlternateLanguage:
          BakongConfig.merchantCityAlternateLanguage.isEmpty
              ? null
              : BakongConfig.merchantCityAlternateLanguage,
      expirationTimestamp: expirationTimestamp,
    );

    final result = _bakongKhqr.generateMerchant(merchantInfo);

    if (!result.isSuccess) {
      throw Exception(result.status.message ?? 'KHQR generation failed');
    }

    final data = result.data!;
    final qr = data.qr;
    final md5 = data.md5Hash;

    if (kDebugMode) {
      debugPrint('KHQR qr length: ${qr.length} | md5: $md5');
    }

    return KHQRResult(qr: qr, md5: md5);
  }
}
