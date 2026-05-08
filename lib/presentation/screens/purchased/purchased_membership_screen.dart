import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../providers/app_providers.dart';
import '../../providers/purchased_provider.dart';
import '../../widgets/app_error_view.dart';
import '../../widgets/app_loader.dart';
import '../connection_error/connection_error_screen.dart'
    show NoInternetStrings;
import 'purchased_shared.dart';

class PurchasedMembershipScreen extends ConsumerStatefulWidget {
  const PurchasedMembershipScreen({super.key});

  @override
  ConsumerState<PurchasedMembershipScreen> createState() =>
      _PurchasedMembershipScreenState();
}

class _PurchasedMembershipScreenState
    extends ConsumerState<PurchasedMembershipScreen>
    with AutomaticKeepAliveClientMixin {
  late final ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_onScroll);
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final pos = _scrollController.position;
    if (pos.pixels < pos.maxScrollExtent - 300) return;
    ref.read(purchasedMembershipsProvider.notifier).loadMoreMemberships();
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final state = ref.watch(purchasedMembershipsProvider);

    return PurchasedScaffoldShell(
      activeType: PurchasedMenuType.memberships,
      child: _buildBody(state),
    );
  }

  Widget _buildBody(PurchasedMembershipsState state) {
    if (state.isLoading && state.memberships.isEmpty) {
      return const AppLoader();
    }
    if (state.error != null && state.memberships.isEmpty) {
      return AppErrorView(
        message:
            state.error == kNoInternetError ? NoInternetStrings.title : state.error!,
        onRetry: () => ref.read(purchasedMembershipsProvider.notifier).refresh(),
      );
    }

    final items = state.memberships;
    return RefreshIndicator(
      color: AppColors.navGold,
      onRefresh: () => ref.read(purchasedMembershipsProvider.notifier).refresh(),
      child: ListView.builder(
        key: const PageStorageKey<String>('purchased-memberships-screen-list'),
        controller: _scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenHorizontal,
          vertical: AppSpacing.sm,
        ),
        itemCount: items.isEmpty ? 1 : items.length + (state.isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (items.isEmpty) {
            return const SizedBox(
              height: 360,
              child: Center(
                child: Text(
                  purchasedEmptyKhmer,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          }
          if (index >= items.length) {
            return const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Center(child: AppLoader()),
            );
          }
          final m = items[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
              color: AppColors.surface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                title: Text(
                  m.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 16,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: PurchasedInfoTable(
                    id: m.id,
                    amount: formatPurchasedAmount(m.amount),
                    purchaseDate: m.purchaseDate ?? purchasedDatePlaceholder,
                    remarks: m.remarks,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
