import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Khmer labels for alert dialog.
class _KhmerAlertLabels {
  static const String error = 'កំហុស';
  static const String notification = 'ជូនដំណឹង';
  static const String ok = 'យល់ព្រម';
}

/// Modal/alert box in Khmer: title (Error or Notification), message, and bottom-center OK button.
class AppAlertDialog extends StatelessWidget {
  const AppAlertDialog({
    super.key,
    required this.isError,
    required this.message,
    this.onPressed,
  });

  /// true = show "កំហុស" (Error), false = show "ជូនដំណឹង" (Notification).
  final bool isError;
  final String message;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final title =
        isError ? _KhmerAlertLabels.error : _KhmerAlertLabels.notification;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.md,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.navGold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: SizedBox(
                width: 120,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onPressed?.call();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor:
                        isError ? AppColors.error : AppColors.navGold,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(_KhmerAlertLabels.ok),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a Khmer alert dialog (Error or Notification). OK button closes the dialog.
void showKhmerAlert(
  BuildContext context, {
  required bool isError,
  required String message,
  VoidCallback? onOk,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (context) => AppAlertDialog(
      isError: isError,
      message: message,
      onPressed: onOk,
    ),
  );
}
