import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/user_model.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_alert_dialog.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/app_loader.dart';
import '../../widgets/top_nav_icon_buttons.dart';

/// Your Account: Username (read-only), Your Name (display_name), Email (editable), Save.
/// Top nav: back to account, title in Khmer.
class YourAccountScreen extends ConsumerStatefulWidget {
  const YourAccountScreen({super.key});

  @override
  ConsumerState<YourAccountScreen> createState() => _YourAccountScreenState();
}

class _YourAccountScreenState extends ConsumerState<YourAccountScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  bool _initialized = false;
  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _initFromUser(UserModel? user) {
    if (user == null || _initialized) return;
    _initialized = true;
    _nameController.text = user.displayName ?? '';
    _emailController.text = user.email;
  }

  static final RegExp _emailRegex = RegExp(
    r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
  );

  bool _isValidEmail(String value) {
    if (value.isEmpty) return true;
    return _emailRegex.hasMatch(value);
  }

  Future<void> _save() async {
    final displayName = _nameController.text.trim();
    final email = _emailController.text.trim();

    if (email.isNotEmpty && !_isValidEmail(email)) {
      if (mounted) {
        showKhmerAlert(
          context,
          isError: true,
          message: 'អ៉ីមែលមិនត្រឹមត្រូវ សូមបញ្ចូលអ៉ីមែលដែលអាចប្រើបាន',
        );
      }
      return;
    }

    setState(() => _isLoading = true);
    final result = await ref.read(authServiceProvider).updateUserInfo(
          displayName: displayName,
          email: email,
        );
    if (!mounted) return;
    setState(() => _isLoading = false);

    result.when(
      success: (message) async {
        await ref.read(authServiceProvider).updateStoredUser(
              displayName: displayName.isEmpty ? null : displayName,
              email: email.isEmpty ? null : email,
            );
        ref.invalidate(currentUserProvider);
        if (mounted) {
          showKhmerAlert(
            context,
            isError: false,
            message: message.isNotEmpty ? message : 'រក្សាទុករួចហើយ',
            onOk: () => context.go(AppRoutes.account),
          );
        }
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
    final userAsync = ref.watch(currentUserProvider);
    return userAsync.when(
      data: (user) {
        _initFromUser(user);
        final username = user?.username?.trim().isNotEmpty == true
            ? user!.username!
            : (user?.id ?? '');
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
              'គណនីរបស់អ្នក',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            centerTitle: false,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1.0),
              child: Container(
                  color: AppColors.border.withOpacity(0.2), height: 1.0),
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
                _buildLabel('Username', Icons.alternate_email_rounded),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border:
                        Border.all(color: AppColors.border.withOpacity(0.5)),
                  ),
                  child: Row(
                    children: [
                      _fieldLeadingIcon(Icons.account_circle_rounded),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          username,
                          style: GoogleFonts.hanuman(
                              color: AppColors.textSecondary, fontSize: 16),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _buildLabel('ឈ្មោះរបស់អ្នក', Icons.badge_outlined),
                const SizedBox(height: 8),
                TextField(
                  controller: _nameController,
                  enabled: !_isLoading,
                  style: GoogleFonts.hanuman(
                      color: AppColors.textPrimary, fontSize: 16),
                  decoration: _inputDecoration(
                    hintText: 'បញ្ចូលឈ្មោះ',
                    prefixIcon: Icons.person_rounded,
                  ),
                ),
                const SizedBox(height: 24),
                _buildLabel('អ៉ីមែល', Icons.mail_outline_rounded),
                const SizedBox(height: 8),
                TextField(
                  controller: _emailController,
                  enabled: !_isLoading,
                  keyboardType: TextInputType.emailAddress,
                  style: GoogleFonts.hanuman(
                      color: AppColors.textPrimary, fontSize: 16),
                  decoration: _inputDecoration(
                    hintText: 'បញ្ចូលអ៉ីមែល',
                    prefixIcon: Icons.mark_email_unread_outlined,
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
                              const Icon(Icons.save_rounded, size: 22),
                              const SizedBox(width: 10),
                              Text(
                                'រក្សាទុក',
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
          bottomNavigationBar: const AppBottomNav(currentIndex: -1),
          floatingActionButton: const AppBottomNavCenterFab(),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerDocked,
        );
      },
      loading: () => Scaffold(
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
            'គណនីរបស់អ្នក',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          centerTitle: false,
        ),
        body: const Center(child: AppLoader()),
        bottomNavigationBar: const AppBottomNav(currentIndex: -1),
        floatingActionButton: const AppBottomNavCenterFab(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      ),
      error: (_, __) => Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
            child: TopNavBackIconButton(
              onPressed: () => context.go(AppRoutes.account),
            ),
          ),
          title: Text(
            'គណនីរបស់អ្នក',
            style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w600),
          ),
          centerTitle: false,
        ),
        body: const Center(
            child: Text('Could not load account.',
                style: TextStyle(color: AppColors.textSecondary))),
        bottomNavigationBar: const AppBottomNav(currentIndex: -1),
        floatingActionButton: const AppBottomNavCenterFab(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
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

  Widget _fieldLeadingIcon(IconData icon) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.navGold.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.navGold.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, color: AppColors.navGold, size: 22),
    );
  }

  InputDecoration _inputDecoration({
    required String hintText,
    required IconData prefixIcon,
  }) {
    final borderColor = AppColors.border.withOpacity(0.5);
    return InputDecoration(
      hintText: hintText,
      hintStyle:
          GoogleFonts.hanuman(color: AppColors.textSecondary, fontSize: 14),
      filled: true,
      fillColor: AppColors.surface,
      prefixIcon: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Icon(prefixIcon, color: AppColors.navGold, size: 22),
      ),
      prefixIconConstraints: const BoxConstraints(minWidth: 48, minHeight: 48),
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
