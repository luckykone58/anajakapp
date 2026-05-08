import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:screenshot/screenshot.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/services/khqr_service.dart';
import '../../../data/storage/user_storage.dart';
import '../../../presentation/providers/app_providers.dart';

/// Full-screen KHQR payment UI: timer, QR from [KHQRService], amount, close and screenshot actions.
/// Polls checkMD5 every 10s (first after 10s); on success calls [onPaymentSuccess] and pops.
class KHQRPaymentScreen extends StatefulWidget {
  const KHQRPaymentScreen({
    super.key,
    this.price,
    this.movieId,
    this.couponCode,
    this.membershipPlanId,
    this.onClose,
    this.onPaymentSuccess,
  });

  final dynamic price;

  /// Movie ID (video_id) for checkMD5.
  final String? movieId;

  /// Sent to checkMD5 as `coupon` after validateCoupon (refresh==0).
  final String? couponCode;

  /// When set (membership purchase), checkMD5 uses `video_id` = 0, `coupon` = null, `plan_id` = this.
  final int? membershipPlanId;
  final VoidCallback? onClose;

  /// Called when checkMD5 returns true; then screen pops. Use to invalidate movie details.
  final VoidCallback? onPaymentSuccess;

  @override
  State<KHQRPaymentScreen> createState() => _KHQRPaymentScreenState();
}

class _KHQRPaymentScreenState extends State<KHQRPaymentScreen> {
  static const int _timerSeconds = 300; // 5 minutes
  int _timeLeft = _timerSeconds;
  Timer? _timer;
  Timer? _pollTimer;
  late final Future<KHQRResult> _khqrFuture;
  final ScreenshotController _screenshotController = ScreenshotController();
  late final DateTime _screenStartedAt;
  bool _pollStarted = false;
  int _attempt = 1;
  String _lastMd5 = '';

  @override
  void initState() {
    super.initState();
    _screenStartedAt = DateTime.now();
    final amount = widget.price != null
        ? (widget.price is num
            ? (widget.price as num).toDouble()
            : double.tryParse(widget.price.toString()))
        : null;
    _khqrFuture = KHQRService.generateQR(amount: amount, currency: 'USD');
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() => _timeLeft--);
      } else {
        _timer?.cancel();
        if (mounted)
          (widget.onClose ?? () => Navigator.of(context).pop()).call();
      }
    });
  }

  /// Start polling after 10s, then every 10s. First call at t=10s with attempt=1.
  void _startPolling(String md5) {
    if (!mounted) return;
    _lastMd5 = md5;
    _pollTimer?.cancel();
    _pollTimer = Timer(const Duration(seconds: 10), _checkMd5);
  }

  Future<void> _checkMd5() async {
    if (!mounted) return;
    final userId = await UserStorage.getUserId();
    final isMembership = widget.membershipPlanId != null;
    final videoId = isMembership ? '0' : (widget.movieId ?? '');
    final coupon = isMembership ? null : widget.couponCode;
    final planId = isMembership ? widget.membershipPlanId! : 0;
    final apiClient =
        ProviderScope.containerOf(context).read(apiClientProvider);
    final result = await apiClient.post(
      'checkMD5',
      body: <String, dynamic>{
        'md5': _lastMd5,
        'user_id': userId?.toString() ?? '0',
        'video_id': videoId,
        'attempt': _attempt.toString(),
        'coupon': coupon,
        'plan_id': planId,
      },
    );
    if (!mounted) return;
    result.when(
      success: (data) {
        final ok = data['success'] == true || data['data'] == true;
        if (ok) {
          _pollTimer?.cancel();
          widget.onPaymentSuccess?.call();
          Navigator.of(context).pop();
        } else {
          _scheduleNextPoll();
        }
      },
      failure: (_, __) => _scheduleNextPoll(),
    );
  }

  void _scheduleNextPoll() {
    if (!mounted) return;
    _attempt++;
    _pollTimer?.cancel();
    _pollTimer = Timer(const Duration(seconds: 10), _checkMd5);
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _saveQrToGallery() async {
    final pixelRatio = MediaQuery.of(context).devicePixelRatio;
    final bytes = await _screenshotController.capture(
      delay: const Duration(milliseconds: 50),
      pixelRatio: pixelRatio,
    );
    if (bytes == null || !mounted) return;
    try {
      final hasAccess = await Gal.hasAccess();
      if (!hasAccess && mounted) {
        await Gal.requestAccess();
      }
      if (!mounted) return;
      await Gal.putImageBytes(bytes);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('រូបថតរក្សាទុកក្នុង Gallery រួចរាល់។'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on MissingPluginException catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'កម្មវិធីត្រូវបិទចេញហើយបើកឡើងវិញ (ឬដំឡើងឡើងវិញ) រួចព្យាយាមថតចំលងម្តងទៀត។',
            ),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
            duration: Duration(seconds: 5),
          ),
        );
      }
    } on GalException catch (e) {
      if (mounted) {
        final msg = e.type == GalExceptionType.accessDenied
            ? 'សូមអនុញ្ញាតចូលប្រើ Gallery។'
            : 'រក្សាទុកមិនបានសម្រាប់។';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('កំហុស៖ $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  String _formatQrDateLine() {
    final t = _screenStartedAt;
    return '${t.year}-${t.month.toString().padLeft(2, '0')}-${t.day.toString().padLeft(2, '0')} '
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}:${t.second.toString().padLeft(2, '0')}';
  }

  String _formatAmount(dynamic price) {
    if (price == null) return '—';
    if (price is num)
      return price is int ? price.toString() : price.toStringAsFixed(2);
    return price.toString().trim();
  }

  @override
  Widget build(BuildContext context) {
    final amountStr = _formatAmount(widget.price);
    final showKhqr = true; // flutter_bakong_khqr supports Android and iOS

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(30),
              border:
                  Border.all(color: AppColors.textPrimary.withOpacity(0.08)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: AppSpacing.md),
                        child: Text(
                          'យើងរងចាំទទួលប្រាក់',
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.textPrimary, size: 28),
                      onPressed:
                          widget.onClose ?? () => Navigator.of(context).pop(),
                    ),
                  ],
                ),

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.md,
                    0,
                    AppSpacing.md,
                    0,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          value: _timeLeft / _timerSeconds,
                          strokeWidth: 2,
                          color: AppColors.primary,
                          backgroundColor: AppColors.loaderTrack,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(_timeLeft),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    0,
                    AppSpacing.screenHorizontal,
                    10,
                  ),
                  child: Text(
                    'សូមស្កេនទូទាត់ទឹកប្រាក់តាម \nQR Code ខាងក្រោម',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),

                // QR Card
                if (showKhqr)
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenHorizontal * 2,
                    ),
                    child: FutureBuilder<KHQRResult>(
                      future: _khqrFuture,
                      builder: (context, snapshot) {
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return SizedBox(
                            width: 280 * 0.85,
                            height: 340 * 0.85,
                            child: CustomPaint(
                              painter:
                                  QRCornersPainter(color: AppColors.primary),
                              child: const Padding(
                                padding: EdgeInsets.all(24),
                                child: Center(
                                  child: CircularProgressIndicator(
                                      color: AppColors.primary),
                                ),
                              ),
                            ),
                          );
                        }
                        if (snapshot.hasError ||
                            !snapshot.hasData ||
                            snapshot.data!.qr.isEmpty) {
                          return SizedBox(
                            width: 280 * 0.85,
                            height: 340 * 0.85,
                            child: CustomPaint(
                              painter:
                                  QRCornersPainter(color: AppColors.primary),
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.error_outline,
                                        color: AppColors.textTertiary,
                                        size: 48),
                                    const SizedBox(height: 8),
                                    Text(
                                      snapshot.hasError
                                          ? '${snapshot.error}'
                                          : 'Could not generate KHQR',
                                      style: const TextStyle(
                                          color: AppColors.textSecondary,
                                          fontSize: 12),
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }
                        final khqr = snapshot.data!;
                        if (!_pollStarted) {
                          _pollStarted = true;
                          WidgetsBinding.instance.addPostFrameCallback(
                              (_) => _startPolling(khqr.md5));
                        }
                        return Screenshot(
                          controller: _screenshotController,
                          child: CustomPaint(
                            painter: QRCornersPainter(color: AppColors.primary),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              child: Card(
                                color: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Column(
                                  children: [
                                    Container(
                                      width: double.infinity,
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        borderRadius:
                                            const BorderRadius.vertical(
                                                top: Radius.circular(20)),
                                      ),
                                      child: const Text(
                                        'KHQR',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 2,
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: AppSpacing.screenHorizontal,
                                        vertical: 12,
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                amountStr,
                                                style: const TextStyle(
                                                  color: Colors.black,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              const Text('USD',
                                                  style: TextStyle(
                                                      color: Colors.black,
                                                      fontSize: 18)),
                                            ],
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.all(12),
                                            decoration: BoxDecoration(
                                              border: Border.all(
                                                  color: Colors.black12),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                QrImageView(
                                                  data: khqr.qr,
                                                  version: QrVersions.auto,
                                                  size: 180 * 0.85,
                                                  backgroundColor: Colors.white,
                                                ),
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 6,
                                                      vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: AppColors.primary,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: const Text(
                                                    'AnajakHD',
                                                    style: TextStyle(
                                                      color:
                                                          AppColors.textPrimary,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 10,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            _formatQrDateLine(),
                                            style: const TextStyle(
                                              color: Colors.grey,
                                              fontSize: 10,
                                              letterSpacing: 1.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 12),
                const Text(
                  'សូម scan QR ឬ ចម្លង screenshot \nដើម្បីយកទៅទូទាត់គ្រប់កម្មវិធី ធនាគារ',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 8),
                const Text(
                  'បញ្ជាក់: KHQR មួយសម្រាប់ស្កេនបានតែម្តងគត់!',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.error,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'បន្ទាប់ពីបង់ប្រាក់រួច លោកអ្នកអាចទស្សនារឿងបានភ្លាមៗ',
                  textAlign: TextAlign.center,
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),

                const SizedBox(height: 10),

                // Bottom Action Button
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenHorizontal,
                    0,
                    AppSpacing.screenHorizontal,
                    20,
                  ),
                  child: ElevatedButton(
                    onPressed: _saveQrToGallery,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size(double.infinity, 60),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'ទាញយក KHQR',
                          style: TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        SizedBox(width: 10),
                        Icon(Icons.camera_alt_outlined),
                      ],
                    ),
                  ),
                ),

                // Android Navigation Bar Mock
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      Icon(Icons.arrow_back_ios_new,
                          color: AppColors.textTertiary.withOpacity(0.6),
                          size: 18),
                      Icon(Icons.circle_outlined,
                          color: AppColors.textTertiary.withOpacity(0.6),
                          size: 18),
                      Icon(Icons.crop_square,
                          color: AppColors.textTertiary.withOpacity(0.6),
                          size: 18),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class QRCornersPainter extends CustomPainter {
  QRCornersPainter({this.color});

  final Color? color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color ?? AppColors.primary
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke;

    const double l = 20.0;
    const double r = 8.0;

    // Top Left
    canvas.drawPath(
      Path()
        ..moveTo(0, l)
        ..lineTo(0, r)
        ..quadraticBezierTo(0, 0, r, 0)
        ..lineTo(l, 0),
      paint,
    );
    // Top Right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - l, 0)
        ..lineTo(size.width - r, 0)
        ..quadraticBezierTo(size.width, 0, size.width, r)
        ..lineTo(size.width, l),
      paint,
    );
    // Bottom Left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - l)
        ..lineTo(0, size.height - r)
        ..quadraticBezierTo(0, size.height, r, size.height)
        ..lineTo(l, size.height),
      paint,
    );
    // Bottom Right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - l, size.height)
        ..lineTo(size.width - r, size.height)
        ..quadraticBezierTo(
            size.width, size.height, size.width, size.height - r)
        ..lineTo(size.width, size.height - l),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
