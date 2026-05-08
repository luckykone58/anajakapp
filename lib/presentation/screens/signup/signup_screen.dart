import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_alert_dialog.dart';
import '../../widgets/top_nav_icon_buttons.dart';
import '../../widgets/google_sign_in_button.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  static const int _minPasswordLength = 6;

  bool _obscurePassword = true;
  bool _isLoading = false;
  final TextEditingController _fullNameController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String? _fullNameError;
  String? _usernameError;
  String? _passwordError;

  bool get _isFormValid =>
      _fullNameController.text.trim().isNotEmpty &&
      _usernameController.text.trim().isNotEmpty &&
      _passwordController.text.trim().isNotEmpty &&
      _passwordController.text.length >= _minPasswordLength &&
      _fullNameError == null &&
      _usernameError == null &&
      _passwordError == null;

  @override
  void initState() {
    super.initState();
    _fullNameController.addListener(_validateForm);
    _usernameController.addListener(_validateForm);
    _passwordController.addListener(_validateForm);
  }

  void _validateForm() {
    setState(() {
      final fullName = _fullNameController.text.trim();
      final username = _usernameController.text.trim();
      final password = _passwordController.text;

      _fullNameError =
          fullName.isEmpty ? 'ត្រូវបំពេញនាមត្រកូល និងនាមខ្លួន' : null;
      _usernameError = username.isEmpty ? 'ត្រូវបំពេញឈ្មោះអ្នកប្រើ' : null;

      if (password.isEmpty) {
        _passwordError = 'ត្រូវបំពេញលេខសម្ងាត់';
      } else if (password.length < _minPasswordLength) {
        _passwordError = 'លេខសម្ងាត់យ៉ាងហោចណាស់ $_minPasswordLength តួអក្សរ';
      } else {
        _passwordError = null;
      }
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitSignup() async {
    final fullName = _fullNameController.text.trim();
    final username = _usernameController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _fullNameError =
          fullName.isEmpty ? 'ត្រូវបំពេញនាមត្រកូល និងនាមខ្លួន' : null;
      _usernameError = username.isEmpty ? 'ត្រូវបំពេញឈ្មោះអ្នកប្រើ' : null;
      if (password.isEmpty) {
        _passwordError = 'ត្រូវបំពេញលេខសម្ងាត់';
      } else if (password.length < _minPasswordLength) {
        _passwordError = 'លេខសម្ងាត់យ៉ាងហោចណាស់ $_minPasswordLength តួអក្សរ';
      } else {
        _passwordError = null;
      }
    });

    if (_fullNameError != null ||
        _usernameError != null ||
        _passwordError != null) {
      return;
    }

    setState(() => _isLoading = true);

    final authService = ref.read(authServiceProvider);
    final result = await authService.signupUser(
      username: username,
      password: password,
      fullName: fullName,
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (_) {
        ref.read(authStateNotifierProvider).setLoggedIn(true);
        context.go(AppRoutes.home);
      },
      failure: (message, _) {
        showKhmerAlert(
          context,
          isError: true,
          message: message.isNotEmpty ? message : 'មានបញ្ហាក្នុងការចុះឈ្មោះ',
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
          child: TopNavBackIconButton(
            onPressed: _isLoading ? null : () => context.go(AppRoutes.welcome),
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              _buildHeaderLogo(),
              const SizedBox(height: 24),
              Text(
                'បង្កើតគណនី',
                style: GoogleFonts.hanuman(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 40),
              _buildLabel('នាមត្រកូល និងនាមខ្លួន', Icons.badge_outlined),
              const SizedBox(height: 8),
              TextField(
                controller: _fullNameController,
                cursorColor: AppColors.error,
                enabled: !_isLoading,
                style: GoogleFonts.hanuman(
                    color: AppColors.textPrimary, fontSize: 16),
                decoration: _signupInputDecoration(
                  hintText: 'នាមត្រកូល និងនាមខ្លួន',
                  prefixIcon: Icons.person_rounded,
                  errorText: _fullNameError,
                  enabledBorderColor: AppColors.error,
                  focusedBorderColor: AppColors.error,
                  focusedBorderWidth: 2,
                ),
              ),
              const SizedBox(height: 24),
              _buildLabel('ឈ្មោះអ្នកប្រើ', Icons.account_circle_rounded),
              const SizedBox(height: 8),
              TextField(
                controller: _usernameController,
                cursorColor: AppColors.error,
                enabled: !_isLoading,
                style: GoogleFonts.hanuman(
                    color: AppColors.textPrimary, fontSize: 16),
                decoration: _signupInputDecoration(
                  hintText: 'បញ្ញូលលេខទូរសព័ ឬអុីម៉ែលរបស់អ្នក',
                  prefixIcon: Icons.alternate_email_rounded,
                  errorText: _usernameError,
                  enabledBorderColor: _usernameError != null
                      ? AppColors.error
                      : AppColors.textTertiary,
                  focusedBorderColor: AppColors.textPrimary,
                  focusedBorderWidth: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              _buildLabel('លេខសម្ងាត់', Icons.lock_outline_rounded),
              const SizedBox(height: 8),
              TextField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                enabled: !_isLoading,
                style: GoogleFonts.hanuman(
                    color: AppColors.textPrimary, fontSize: 16),
                decoration: _signupInputDecoration(
                  hintText:
                      'បញ្ចូលលេខសម្ងាត់ (យ៉ាងហោចណាស់ $_minPasswordLength តួអក្សរ)',
                  prefixIcon: Icons.vpn_key_rounded,
                  errorText: _passwordError,
                  enabledBorderColor: _passwordError != null
                      ? AppColors.error
                      : AppColors.textTertiary,
                  focusedBorderColor: AppColors.textPrimary,
                  focusedBorderWidth: 1.5,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () {
                      setState(() => _obscurePassword = !_obscurePassword);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 40),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed:
                      (_isFormValid && !_isLoading) ? _submitSignup : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: (_isFormValid && !_isLoading)
                        ? AppColors.navGold
                        : AppColors.surface,
                    foregroundColor: (_isFormValid && !_isLoading)
                        ? const Color(0xFF1A0800)
                        : AppColors.textSecondary,
                    disabledForegroundColor: AppColors.textSecondary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            backgroundColor: Colors.black26,
                            valueColor: AlwaysStoppedAnimation<Color>(
                                Color(0xFF1A0800)),
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.person_add_rounded, size: 22),
                            const SizedBox(width: 10),
                            Text(
                              'ចុះឈ្មោះ',
                              style: GoogleFonts.hanuman(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1A0800),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 20),
              GoogleSignInButton(enabled: !_isLoading),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'តើអ្នកមានគណនីហើយឬ? ',
                    style: GoogleFonts.hanuman(
                        color: AppColors.textSecondary, fontSize: 14),
                  ),
                  GestureDetector(
                    onTap:
                        _isLoading ? null : () => context.go(AppRoutes.login),
                    child: Text(
                      'ចូលគណនី',
                      style: GoogleFonts.hanuman(
                        color: AppColors.error,
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, IconData icon) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Icon(icon, size: 22, color: AppColors.navGold),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: GoogleFonts.hanuman(
                  fontSize: 16, fontWeight: FontWeight.w600),
              children: [
                TextSpan(
                  text: text,
                  style: const TextStyle(color: AppColors.textPrimary),
                ),
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: AppColors.error),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  InputDecoration _signupInputDecoration({
    required String hintText,
    required IconData prefixIcon,
    String? errorText,
    required Color enabledBorderColor,
    required Color focusedBorderColor,
    double focusedBorderWidth = 1.5,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hintText,
      hintStyle:
          GoogleFonts.hanuman(color: AppColors.textSecondary, fontSize: 14),
      errorText: errorText,
      filled: true,
      fillColor: AppColors.surface,
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Icon(prefixIcon, color: AppColors.navGold, size: 22),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
      suffixIcon: suffixIcon,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: enabledBorderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: focusedBorderColor, width: focusedBorderWidth),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide:
            BorderSide(color: enabledBorderColor.withValues(alpha: 0.45)),
      ),
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.sm),
    );
  }

  /// Same display as [AppTopBar] on Home: 70px-tall logo, [BoxFit.fitHeight].
  Widget _buildHeaderLogo() {
    return Image.asset(
      AppAssets.logo,
      height: AppSpacing.homeTopBarLogoDisplayHeight,
      fit: BoxFit.fitHeight,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, __, ___) => SizedBox(
        height: AppSpacing.homeTopBarLogoDisplayHeight,
        width: AppSpacing.homeTopBarLogoDisplayHeight,
        child: Icon(
          Icons.movie,
          color: AppColors.error,
          size: AppSpacing.homeTopBarLogoDisplayHeight * 0.55,
        ),
      ),
    );
  }
}
