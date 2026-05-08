import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/errors/no_internet_exception.dart';
import '../../../core/helpers/result.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/user_model.dart';
import '../../../data/storage/storage_keys.dart';
import '../../providers/app_providers.dart';
import '../../providers/global_offline_provider.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/top_nav_icon_buttons.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool isNotifEnabled = false;

  /// Local-only avatar bytes (persisted as base64 in [StorageKeys.localProfileAvatarBase64]).
  Uint8List? _localAvatarBytes;

  @override
  void initState() {
    super.initState();
    _loadAllowNotifications();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshUserAccount();
      _loadLocalAvatar();
    });
  }

  Future<void> _refreshUserAccount() async {
    try {
      final result = await ref.read(authServiceProvider).fetchUserAccount();
      if (!mounted) return;
      if (result is Success<UserModel>) {
        ref.invalidate(currentUserProvider);
      }
    } on NoInternetException {
      if (mounted) flagGlobalOfflineFromRef(ref);
    } catch (_) {}
  }

  Future<void> _loadAllowNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getInt(StorageKeys.allowNotifications) ?? 0;
      if (mounted) setState(() => isNotifEnabled = value == 1);
    } catch (_) {
      if (mounted) setState(() => isNotifEnabled = false);
    }
  }

  Future<void> _saveAllowNotifications(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(StorageKeys.allowNotifications, enabled ? 1 : 0);
    } catch (_) {}
  }

  static const int _avatarMaxDim = 512;
  static const int _avatarJpegQuality = 88;

  Future<void> _loadLocalAvatar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final b64 = prefs.getString(StorageKeys.localProfileAvatarBase64);
      if (b64 == null || b64.isEmpty) return;
      final bytes = base64Decode(b64);
      if (bytes.isEmpty) return;
      if (mounted) setState(() => _localAvatarBytes = bytes);
    } catch (_) {}
  }

  Future<void> _persistAvatarBytes(Uint8List bytes) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        StorageKeys.localProfileAvatarBase64,
        base64Encode(bytes),
      );
      if (mounted) setState(() => _localAvatarBytes = bytes);
    } catch (_) {}
  }

  Future<void> _clearLocalAvatar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(StorageKeys.localProfileAvatarBase64);
      if (mounted) setState(() => _localAvatarBytes = null);
    } catch (_) {}
  }

  Future<void> _pickAvatarFromGallery() async {
    final messenger = ScaffoldMessenger.maybeOf(context);
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _avatarMaxDim.toDouble(),
        maxHeight: _avatarMaxDim.toDouble(),
        imageQuality: _avatarJpegQuality,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return;
      await _persistAvatarBytes(bytes);
    } catch (_) {
      messenger?.showSnackBar(
        const SnackBar(
          content: Text('មិនអាចរើសរូបបានទេ'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showAvatarOptionsSheet() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined,
                  color: AppColors.navGold),
              title: const Text(
                'រើសរូបភាព',
                style: TextStyle(color: AppColors.textPrimary),
              ),
              onTap: () {
                Navigator.pop(ctx);
                _pickAvatarFromGallery();
              },
            ),
            if (_localAvatarBytes != null)
              ListTile(
                leading:
                    const Icon(Icons.delete_outline, color: AppColors.error),
                title: const Text(
                  'លុបរូបតំណាង',
                  style: TextStyle(color: AppColors.textPrimary),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _clearLocalAvatar();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close, color: AppColors.textSecondary),
              title: const Text(
                'បោះបង់',
                style: TextStyle(color: AppColors.textSecondary),
              ),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectableProfileAvatar() {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _showAvatarOptionsSheet,
        customBorder: const CircleBorder(),
        child: Semantics(
          button: true,
          label: 'ផ្លាស់ប្តូររូបតំណាង',
          child: SizedBox(
            width: 64,
            height: 64,
            child: Stack(
              clipBehavior: Clip.none,
              fit: StackFit.expand,
              children: [
                ClipOval(
                  child: _localAvatarBytes != null
                      ? Image.memory(
                          _localAvatarBytes!,
                          fit: BoxFit.cover,
                          width: 64,
                          height: 64,
                          gaplessPlayback: true,
                        )
                      : Container(
                          width: 64,
                          height: 64,
                          decoration: const BoxDecoration(
                            color: AppColors.navGold,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.person,
                              color: Colors.white, size: 40),
                        ),
                ),
                Positioned(
                  right: -2,
                  bottom: -2,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.navGold.withValues(alpha: 0.6),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.2),
                          blurRadius: 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.edit_rounded,
                      size: 14,
                      color: AppColors.navGold.withValues(alpha: 0.95),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Direct message / support (@Anajak_pheapyun).
  static const String _urlTelegramSupport = 'https://t.me/Anajak_pheapyun';

  /// Channel / announcements (existing).
  static const String _urlTelegramChannel = 'https://t.me/AnajakPheapyun';
  static const String _urlFacebook =
      'https://www.facebook.com/profile.php?id=61578782683479';
  static const String _urlWebsite = 'https://www.anajakhd.com';
  static const String _urlYoutube = 'https://www.youtube.com/@AnajakHD';
  static const String _urlTiktok = 'https://www.tiktok.com/@chhii353?lang=en';

  Future<void> _launchExternalUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('មិនអាចបើកតំណភ្ជាប់'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('មិនអាចបើកតំណភ្ជាប់'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    try {
      return _buildBody(context);
    } catch (e, stackTrace) {
      debugPrint('AccountScreen build error: $e');
      debugPrintStack(stackTrace: stackTrace);
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          title: Text('គណនី', style: TextStyle(color: AppColors.textPrimary)),
          leading: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.screenHorizontal),
            child: TopNavBackIconButton(
              onPressed: () => context.go(AppRoutes.home),
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.screenHorizontal,
                vertical: AppSpacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.error_outline,
                      color: AppColors.textSecondary, size: 48),
                  const SizedBox(height: 16),
                  Text(
                    'មានបញ្ហាក្នុងការផ្ទុកគណនី',
                    textAlign: TextAlign.center,
                    style:
                        TextStyle(color: AppColors.textPrimary, fontSize: 16),
                  ),
                  const SizedBox(height: 8),
                  Text('$e',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: const AppBottomNav(currentIndex: -1),
        floatingActionButton: const AppBottomNavCenterFab(),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      );
    }
  }

  Widget _buildBody(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _AccountTopBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.screenHorizontal),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    // Profile Card
                    Container(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.navGold.withOpacity(0.2)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          _buildSelectableProfileAvatar(),
                          const SizedBox(width: 20),
                          Expanded(
                            child: _buildProfileLabel(),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 30),

                    // Quick Stats (tappable)
                    Row(
                      children: [
                        Expanded(
                          child: Center(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () =>
                                    context.push(AppRoutes.purchased),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 4,
                                  ),
                                  child: _buildMembershipStat(),
                                ),
                              ),
                            ),
                          ),
                        ),
                        _buildDivider(),
                        Expanded(
                          child: Center(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                onTap: () =>
                                    context.push(AppRoutes.yourMovies),
                                borderRadius: BorderRadius.circular(16),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8,
                                    horizontal: 4,
                                  ),
                                  child: _buildPurchasedStat(),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 40),
                    Text(
                      'កម្មវិធីទូទៅ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildSettingsItem('អំពីគណនី',
                        onTap: () => context.go(AppRoutes.yourAccount)),
                    const SizedBox(height: 12),
                    _buildSettingsItem('លេខសម្ងាត់',
                        onTap: () => context.go(AppRoutes.changePassword)),
                    const SizedBox(height: 12),
                    _buildSettingsItem(
                      'ទំនាក់ទំនង តេលេក្រាម',
                      leading: _buildTelegramLeadingBadge(),
                      onTap: () => _launchExternalUrl(_urlTelegramSupport),
                    ),

                    const SizedBox(height: 32),

                    Container(
                      padding: const EdgeInsets.all(AppSpacing.sm),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                            color: AppColors.navGold.withOpacity(0.1)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'អនុញ្ញាតសិទ្ធិផ្តល់ការជូនដំណឹង',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: AppColors.background,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                _buildToggleButton('បិទ', !isNotifEnabled, () {
                                  setState(() => isNotifEnabled = false);
                                  _saveAllowNotifications(false);
                                }),
                                _buildToggleButton('បើក', isNotifEnabled, () {
                                  setState(() => isNotifEnabled = true);
                                  _saveAllowNotifications(true);
                                }),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'AnajakHD Media',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildMediaLinkCard(
                              icon: Icons.facebook,
                              label: 'Facebook',
                              onTap: () => _launchExternalUrl(_urlFacebook),
                            ),
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: _buildMediaLinkCard(
                              icon: Icons.language,
                              label: 'Website',
                              onTap: () => _launchExternalUrl(_urlWebsite),
                            ),
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: _buildMediaLinkCard(
                              icon: Icons.play_circle_filled,
                              label: 'YouTube',
                              onTap: () => _launchExternalUrl(_urlYoutube),
                            ),
                          ),
                          SizedBox(width: AppSpacing.xs),
                          Expanded(
                            child: _buildMediaLinkCard(
                              icon: Icons.music_note,
                              label: 'TikTok',
                              onTap: () => _launchExternalUrl(_urlTiktok),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    _buildMediaLinkCard(
                      icon: Icons.send_rounded,
                      label: 'Telegram',
                      onTap: () => _launchExternalUrl(_urlTelegramChannel),
                    ),
                    const SizedBox(height: 72), // Space for bottom nav
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: -1),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildProfileLabel() {
    final userAsync = ref.watch(currentUserProvider);
    return userAsync.when(
      data: (user) {
        final displayName = (user?.displayName ?? '').trim();
        final username = (user?.username ?? '').trim();
        final id = user?.id ?? '';
        // Primary: display_name, else username, else id
        final primary = displayName.isNotEmpty
            ? displayName
            : (username.isNotEmpty ? username : (id.isNotEmpty ? id : '-'));
        final secondary = username.isNotEmpty
            ? 'Username: $username'
            : (id.isNotEmpty ? 'ID: $id' : '');
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              primary,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            if (secondary.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                secondary,
                style: TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ],
        );
      },
      loading: () => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Username: -',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
      error: (_, __) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Username: -',
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMembershipStat() {
    try {
      final membershipAsync = ref.watch(membershipProvider);
      final value = membershipAsync.valueOrNull;
      final planId = value?.planId;
      final planName = value?.planName?.trim();
      final isExpired = value?.isExpired == true;
      final expiry = value?.expiry?.trim();
      final label = (planId != null &&
              planId.isNotEmpty &&
              planName != null &&
              planName.isNotEmpty)
          ? planName
          : 'មិនមាន';
      return Column(
        children: [
          Icon(Icons.credit_card, color: AppColors.navGold, size: 31),
          const SizedBox(height: 8),
          Text('គម្រោងសមាជិក',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary)),
          if (expiry != null && expiry.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              'ផុតកំណត់: ${expiry.split(' ').first}',
              style: TextStyle(
                fontSize: 13,
                color: isExpired ? Colors.red : AppColors.success,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      );
    } catch (_) {
      return _buildStatItem(Icons.credit_card, 'គម្រោងសមាជិក', 'មិនមាន');
    }
  }

  Widget _buildPurchasedStat() {
    try {
      final userAsync = ref.watch(currentUserProvider);
      final user = userAsync.valueOrNull;
      final count = user?.totalPurchasedVideos ?? 0;
      return _buildStatItem(Icons.shopping_bag_outlined, 'រឿងបានទិញ', '$count');
    } catch (_) {
      return _buildStatItem(Icons.shopping_bag_outlined, 'រឿងបានទិញ', '0');
    }
  }

  Widget _buildStatItem(IconData icon, String label, String value) {
    return Column(
      children: [
        Icon(icon, color: AppColors.navGold, size: 31),
        const SizedBox(height: 8),
        Text(label,
            style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
        const SizedBox(height: 4),
        Text(value,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary)),
      ],
    );
  }

  Widget _buildDivider() {
    return Container(
      height: 40,
      width: 1,
      color: AppColors.border.withOpacity(0.2),
    );
  }

  /// Telegram brand circle (paper plane) for settings row.
  Widget _buildTelegramLeadingBadge({double size = 32}) {
    return Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(
        color: Color(0xFF0088CC),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.send_rounded,
        color: Colors.white,
        size: size * 0.5,
      ),
    );
  }

  Widget _buildSettingsItem(
    String title, {
    VoidCallback? onTap,
    Widget? leading,
  }) {
    final content = Row(
      children: [
        if (leading != null) ...[
          leading,
          const SizedBox(width: 12),
        ],
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Icon(Icons.chevron_right, color: AppColors.textTertiary),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(AppSpacing.screenHorizontal),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.navGold.withOpacity(0.1)),
      ),
      child: onTap != null
          ? InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(20),
              child: content,
            )
          : content,
    );
  }

  /// Gold tile: icon + label, opens URL. Shadow on outer shell; [InkWell] for tap feedback.
  Widget _buildMediaLinkCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.38),
            blurRadius: 14,
            offset: const Offset(0, 8),
            spreadRadius: -2,
          ),
          BoxShadow(
            color: AppColors.navGold.withValues(alpha: 0.5),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: AppColors.navGold,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          splashColor: Colors.white24,
          highlightColor: Colors.white10,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.max,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 28),
                const SizedBox(height: 10),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildToggleButton(String text, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: active
              ? (text == 'បើក' ? AppColors.navGold : AppColors.surface)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: active ? Colors.white : AppColors.textTertiary,
          ),
        ),
      ),
    );
  }
}

/// Top bar: back to HOME (left), title left-aligned, settings icon (right) -> settings screen.
class _AccountTopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom:
              BorderSide(color: AppColors.border.withOpacity(0.2), width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: 12,
      ),
      child: Row(
        children: [
          TopNavBackIconButton(
            onPressed: () => context.go(AppRoutes.home),
          ),
          const SizedBox(width: 4),
          Text(
            'អំពីគណនី',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          TopNavTrailingIconButton(
            icon: Icons.settings,
            onPressed: () => context.go(AppRoutes.settings),
          ),
        ],
      ),
    );
  }
}
