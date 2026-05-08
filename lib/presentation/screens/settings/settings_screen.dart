import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/storage/storage_keys.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/top_nav_icon_buttons.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _notificationsEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadAllowNotifications();
  }

  Future<void> _loadAllowNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getInt(StorageKeys.allowNotifications) ?? 0;
    if (mounted) setState(() => _notificationsEnabled = value == 1);
  }

  Future<void> _saveAllowNotifications(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(StorageKeys.allowNotifications, enabled ? 1 : 0);
  }

  Future<void> _logout() async {
    await ref.read(authServiceProvider).logout();
    ref.read(authStateNotifierProvider).setLoggedIn(false);
    if (mounted) context.go(AppRoutes.welcome);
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
          'ការកំណត់',
          style: TextStyle(
            color: AppColors.textPrimary,
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.screenHorizontal),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // Features Section
              _buildSectionTitle('មុខងារ'),
              _buildCard(
                children: [
                  _buildSettingRow(
                    label: 'សារជូនដំណឹង',
                    rightWidget: CupertinoSwitch(
                      value: _notificationsEnabled,
                      activeTrackColor: AppColors.navGold,
                      onChanged: (value) {
                        setState(() => _notificationsEnabled = value);
                        _saveAllowNotifications(value);
                      },
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              // General Section
              _buildSectionTitle('ទូទៅ'),
              _buildCard(
                children: [
                  _buildSettingRow(
                    label: 'គោលការណ៍ភាពឯកជន',
                    rightWidget: Icon(Icons.open_in_new,
                        color: AppColors.textSecondary, size: 20),
                    showDivider: true,
                    onTap: () => context.go(AppRoutes.privacyPolicy),
                  ),
                  _buildSettingRow(
                    label: 'លក្ខខណ្ឌនៃការប្រើប្រាស់',
                    rightWidget: Icon(Icons.open_in_new,
                        color: AppColors.textSecondary, size: 20),
                    onTap: () => context.go(AppRoutes.terms),
                  ),
                ],
              ),

              const SizedBox(height: 60),

              // Logout Button
              Center(
                child: TextButton(
                  onPressed: _logout,
                  child: Text(
                    'ចាកចេញ',
                    style: TextStyle(
                      color: AppColors.error,
                      fontSize: 18,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Version Info
              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.navGold,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'S',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'កំណែ 1.0.0 (1)',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 72), // Space for bottom nav
            ],
          ),
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        title,
        style: TextStyle(
          color: AppColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildCard({required List<Widget> children}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.navGold.withOpacity(0.1)),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSettingRow({
    required String label,
    required Widget rightWidget,
    bool showDivider = false,
    VoidCallback? onTap,
  }) {
    final rowContent = Padding(
      padding: const EdgeInsets.all(16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
            ),
          ),
          rightWidget,
        ],
      ),
    );
    return Column(
      children: [
        onTap != null
            ? InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(12),
                child: rowContent,
              )
            : rowContent,
        if (showDivider)
          Divider(
            height: 1,
            color: AppColors.border.withOpacity(0.3),
            indent: 16,
            endIndent: 16,
          ),
      ],
    );
  }
}
