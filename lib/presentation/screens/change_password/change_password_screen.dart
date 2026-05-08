import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_alert_dialog.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/top_nav_icon_buttons.dart';

/// Change password screen: Old Password, New Password, Confirm Password, Save Now.
/// Calls userChangePassword API with user_id, token, current_password, new_password, confirm_password.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _oldController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscureOld = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isLoading = false;
  static const int _minPasswordLength = 6;

  @override
  void dispose() {
    _oldController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final current = _oldController.text;
    final newPass = _newController.text;
    final confirm = _confirmController.text;

    if (current.isEmpty || newPass.isEmpty || confirm.isEmpty) {
      if (mounted) {
        showKhmerAlert(
          context,
          isError: true,
          message: 'សូមបំពេញគ្រប់ចន្លោះទាំងអស់',
        );
      }
      return;
    }
    if (newPass.length < _minPasswordLength) {
      if (mounted) {
        showKhmerAlert(
          context,
          isError: true,
          message:
              'លេខសម្ងាត់ថ្មីត្រូវមានយ៉ាងហោចណាស់ $_minPasswordLength តួអក្សរ',
        );
      }
      return;
    }
    if (newPass != confirm) {
      if (mounted) {
        showKhmerAlert(
          context,
          isError: true,
          message: 'លេខសម្ងាត់ថ្មី និងផ្ទៀងផ្ទាត់មិនដូចគ្នា',
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    final result = await ref.read(authServiceProvider).changePassword(
          currentPassword: current,
          newPassword: newPass,
          confirmPassword: confirm,
        );
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (message) {
        showKhmerAlert(
          context,
          isError: false,
          message: message.isNotEmpty ? message : 'ផ្លាស់ប្តូរលេខសម្ងាត់ជោគជ័យ',
          onOk: () => context.go(AppRoutes.account),
        );
      },
      failure: (msg, _) {
        showKhmerAlert(
          context,
          isError: true,
          message: msg,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
          child: TopNavBackIconButton(
            onPressed: () => context.go(AppRoutes.account),
          ),
        ),
        title: Text(
          'ផ្លាស់ប្តូរលេខសម្ងាត់',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child:
              Container(color: AppColors.border.withOpacity(0.2), height: 1.0),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.md,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildLabel('លេខសម្ងាត់ចាស់', Icons.lock_outline_rounded),
            const SizedBox(height: 8),
            TextField(
              controller: _oldController,
              enabled: !_isLoading,
              obscureText: _obscureOld,
              style: GoogleFonts.hanuman(
                  color: AppColors.textPrimary, fontSize: 16),
              decoration: _passwordDecoration(
                hintText: 'បញ្ចូលលេខសម្ងាត់ចាស់',
                prefixIcon: Icons.key_rounded,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureOld
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => setState(() => _obscureOld = !_obscureOld),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildLabel('លេខសម្ងាត់ថ្មី', Icons.lock_open_rounded),
            const SizedBox(height: 8),
            TextField(
              controller: _newController,
              enabled: !_isLoading,
              obscureText: _obscureNew,
              style: GoogleFonts.hanuman(
                  color: AppColors.textPrimary, fontSize: 16),
              decoration: _passwordDecoration(
                hintText: 'បញ្ចូលលេខសម្ងាត់ថ្មី',
                prefixIcon: Icons.vpn_key_rounded,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureNew
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () => setState(() => _obscureNew = !_obscureNew),
                ),
              ),
            ),
            const SizedBox(height: 24),
            _buildLabel('ផ្ទៀងផ្ទាត់លេខសម្ងាត់', Icons.lock_rounded),
            const SizedBox(height: 8),
            TextField(
              controller: _confirmController,
              enabled: !_isLoading,
              obscureText: _obscureConfirm,
              style: GoogleFonts.hanuman(
                  color: AppColors.textPrimary, fontSize: 16),
              decoration: _passwordDecoration(
                hintText: 'បញ្ចូលផ្ទៀងផ្ទាត់លេខសម្ងាត់',
                prefixIcon: Icons.check_circle_outline_rounded,
                suffixIcon: IconButton(
                  icon: Icon(
                    _obscureConfirm
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.textSecondary,
                  ),
                  onPressed: () =>
                      setState(() => _obscureConfirm = !_obscureConfirm),
                ),
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor:
                      _isLoading ? AppColors.surface : AppColors.navGold,
                  foregroundColor: Colors.white,
                  disabledForegroundColor: Colors.white70,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: _isLoading
                    ? const AppLoadingSpinner(size: 24)
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.lock_reset_rounded, size: 22),
                          const SizedBox(width: 10),
                          Text(
                            'រក្សាទុកឥឡូវ',
                            style: GoogleFonts.hanuman(
                                fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 22, color: AppColors.navGold),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.hanuman(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _passwordDecoration({
    required String hintText,
    required IconData prefixIcon,
    required Widget suffixIcon,
  }) {
    final borderColor = AppColors.border.withOpacity(0.5);
    return InputDecoration(
      hintText: hintText,
      hintStyle:
          GoogleFonts.hanuman(color: AppColors.textSecondary, fontSize: 14),
      filled: true,
      fillColor: AppColors.surface,
      prefixIcon: Padding(
        padding: const EdgeInsets.only(left: 8, right: 4),
        child: Icon(prefixIcon, color: AppColors.navGold, size: 22),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.navGold, width: 1.5),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: borderColor.withValues(alpha: 0.4)),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.sm,
      ),
    );
  }
}
