import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../data/models/membership_plan_model.dart';
import '../../providers/app_providers.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_bottom_nav.dart';
import '../../widgets/top_nav_icon_buttons.dart';
import '../khqr_payment/khqr_payment_screen.dart';

class MembershipScreen extends ConsumerStatefulWidget {
  const MembershipScreen({super.key});

  @override
  ConsumerState<MembershipScreen> createState() => _MembershipScreenState();
}

class _MembershipScreenState extends ConsumerState<MembershipScreen> {
  int _selectedPlanIndex = 0;
  bool _didInitializeDefaultPlan = false;

  /// Horizontal plan cards: viewport height sets card silhouette (rectangular vs near-square).
  static const double _planListViewportHeight = 141; // was 156 (−15)
  static const double _planCardVerticalMargin =
      7; // was sm+xs (24); ~70% reduction
  static const double _planIconTermGap = 5; // was 16
  static const double _planTermPriceGap = 2; // was 8
  static const double _planTagTopOffset = 4; // was -12

  /// Plan card typography (~20% smaller than original 10 / 22 / 28).
  static const double _planCardTagFontSize = 8;
  static const double _planCardTermFontSize = 17.6;
  static const double _planCardPriceFontSize = 22.4;

  int _defaultPlanIndexForCount(int count) {
    if (count <= 0) return 0;
    if (count >= 3) return 1;
    return 0;
  }

  String _planDisplayName(MembershipPlanModel plan) {
    final title = plan.title.trim();
    if (title.isNotEmpty) return title;
    final term = plan.term.trim();
    if (term.isNotEmpty) return term;
    return 'Membership';
  }

  String _buttonTextForPlans(List<MembershipPlanModel> plans) {
    if (plans.isEmpty) return 'ភ្ជាប់គម្រោងសមាជិក';
    final idx = _selectedPlanIndex.clamp(0, plans.length - 1);
    return 'ភ្ជាប់គម្រោងសមាជិក ${_planDisplayName(plans[idx])}';
  }

  void _openKhqrForSelectedPlan() {
    ref.read(membershipPlansProvider).when(
      data: (plans) {
        if (plans.isEmpty || !mounted) return;
        final idx = _selectedPlanIndex.clamp(0, plans.length - 1);
        final plan = plans[idx];
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (ctx) => KHQRPaymentScreen(
              price: plan.amount,
              membershipPlanId: plan.id,
              onClose: () => Navigator.of(ctx).pop(),
              onPaymentSuccess: () {
                ref.invalidate(currentUserProvider);
                ref.invalidate(membershipProvider);
              },
            ),
          ),
        );
      },
      loading: () {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('សូមរង់ចាំផ្ទុកគម្រោង…'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
      error: (_, __) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('មិនអាចបើកការទូទាត់បានទេ'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      },
    );
  }

  static String _formatPrice(double amount) {
    final rounded = (amount * 100).round() / 100;
    final intPart = rounded.truncate();
    final fracPart = ((rounded - intPart) * 100).round().abs();
    final s = intPart.abs().toString();
    final len = s.length;
    final firstGroup = len % 3;
    final buf = StringBuffer();
    if (amount < 0) buf.write('-');
    if (firstGroup > 0) buf.write(s.substring(0, firstGroup));
    for (var i = firstGroup; i < len; i += 3) {
      if (buf.length > 0) buf.write(',');
      buf.write(s.substring(i, i + 3));
    }
    final decimals = fracPart.toString().padLeft(2, '0');
    return '${buf.toString()}.$decimals USD';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background gradient (app theme)
          Container(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment.center,
                radius: 1.0,
                colors: [AppColors.surface, AppColors.background],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                _MembershipTopBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24.0, vertical: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 16),

                        // Horizontal scrollable plans (from getMemberships API)
                        _buildPlansSection(),
                        const SizedBox(height: 24),

                        // CTA button → KHQR with selected plan amount + plan_id for checkMD5
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed:
                                ref.watch(membershipPlansProvider).maybeWhen(
                                      data: (plans) => plans.isEmpty
                                          ? null
                                          : _openKhqrForSelectedPlan,
                                      orElse: () => null,
                                    ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.navGold,
                              foregroundColor: AppColors.background,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 8,
                              shadowColor: AppColors.navGold.withOpacity(0.4),
                            ),
                            child: Text(
                              ref.watch(membershipPlansProvider).maybeWhen(
                                    data: _buttonTextForPlans,
                                    orElse: () => 'ភ្ជាប់គម្រោងសមាជិក',
                                  ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 32),

                        // Feature list
                        Container(
                          padding:
                              const EdgeInsets.all(AppSpacing.screenHorizontal),
                          decoration: BoxDecoration(
                            color: AppColors.background.withOpacity(0.6),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: AppColors.border.withOpacity(0.1),
                            ),
                          ),
                          child: Column(
                            children: [
                              Text(
                                'អត្ថប្រយោជន៍សមាជិក',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 20),
                              _buildFeatureRow(
                                  'ទស្សនាវីដេអូកម្រិតច្បាស់ (Full HD/4K)'),
                              _buildFeatureRow('គ្មានការរំខានដោយពាណិជ្ជកម្ម'),
                              _buildFeatureRow('អាចទស្សនាបានគ្រប់ឧបករណ៍'),
                              _buildFeatureRow('ការគាំទ្រពិសេស ២៤ ម៉ោង'),
                              _buildFeatureRow(
                                  'អាចទស្សនាបានគ្រប់រឿងទាំងអស់ ជាប្រភេទ សមាជិក'),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Notice box
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withOpacity(0.5),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            'ចំណាំ: រាល់ការបង់ប្រាក់សមាជិក គឺសម្រាប់ទស្សនារឿងដែលបានដាក់ជូនសមាជិកតែប៉ុណ្ណោះ។',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      floatingActionButton: const AppBottomNavCenterFab(),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    );
  }

  Widget _buildPlansSection() {
    final plansAsync = ref.watch(membershipPlansProvider);
    return plansAsync.when(
      data: (plans) {
        if (plans.isEmpty) {
          return SizedBox(
            height: 120,
            child: Center(
              child: Text(
                'គ្មានគម្រោងសមាជិក',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
            ),
          );
        }
        final defaultIndex = _defaultPlanIndexForCount(plans.length);
        final selectedIndex = _selectedPlanIndex.clamp(0, plans.length - 1);
        if (selectedIndex != _selectedPlanIndex && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            setState(() => _selectedPlanIndex = selectedIndex);
          });
        } else if (!_didInitializeDefaultPlan && mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            setState(() {
              _selectedPlanIndex = defaultIndex;
              _didInitializeDefaultPlan = true;
            });
          });
        }
        return SizedBox(
          height: _planListViewportHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            physics: const BouncingScrollPhysics(),
            itemCount: plans.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedPlanIndex == index;
              final plan = plans[index];
              final priceStr = _formatPrice(plan.amount);
              final tag = plan.title.trim().isNotEmpty ? plan.title : null;

              return GestureDetector(
                onTap: () => setState(() => _selectedPlanIndex = index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: isSelected ? 200 : 170,
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xs,
                    vertical: _planCardVerticalMargin,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.surface
                        : AppColors.background.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: isSelected
                          ? AppColors.navGold
                          : AppColors.border.withOpacity(0.1),
                      width: 2,
                    ),
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: AppColors.navGold.withOpacity(0.2),
                              blurRadius: 20,
                              spreadRadius: 2,
                            ),
                          ]
                        : [],
                  ),
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.center,
                    children: [
                      if (isSelected && tag != null)
                        Positioned(
                          top: -_planTagTopOffset,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xxs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.navGold,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              tag,
                              style: TextStyle(
                                color: AppColors.background,
                                fontSize: _planCardTagFontSize,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      Align(
                        alignment: const Alignment(0, -0.2),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Symbols.crown_rounded,
                              color: isSelected
                                  ? AppColors.navGold
                                  : AppColors.textTertiary,
                              size: 32,
                            ),
                            SizedBox(height: _planIconTermGap),
                            Text(
                              plan.term,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.textPrimary
                                    : AppColors.textSecondary,
                                fontSize: _planCardTermFontSize,
                                fontWeight: FontWeight.bold,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            SizedBox(height: _planTermPriceGap),
                            Text(
                              priceStr,
                              style: TextStyle(
                                color: AppColors.navGold,
                                fontSize: _planCardPriceFontSize,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => SizedBox(
        height: _planListViewportHeight,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.navGold),
        ),
      ),
      error: (err, _) => SizedBox(
        height: 120,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'ផ្ទុកគម្រោងមិនបាន',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => ref.invalidate(membershipPlansProvider),
                child: Text('ព្យាយាមម្តងទៀត',
                    style: TextStyle(color: AppColors.navGold)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFeatureRow(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.navGold.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.check,
              color: AppColors.navGold,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: AppColors.textPrimary.withOpacity(0.9),
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Top bar: back to Account, title "គម្រោងសមាជិក" (Membership Plan in Khmer).
class _MembershipTopBar extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: AppColors.border.withOpacity(0.2),
            width: 0.5,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenHorizontal,
        vertical: 12,
      ),
      child: Row(
        children: [
          TopNavBackIconButton(
            onPressed: () => context.go(AppRoutes.account),
          ),
          const SizedBox(width: 4),
          Text(
            'គម្រោងសមាជិក',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
