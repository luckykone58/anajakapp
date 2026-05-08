import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../routing/app_router.dart';
import '../../widgets/app_back_bar.dart';

const String purchasedTitleKhmer = 'ទិញរួច';
const String purchasedEmptyKhmer = 'មិនមានទិន្នន័យ';
const String purchasedDatePlaceholder = '—';
const String purchasedAmountLabelKhmer = 'ចំនួនទឹកប្រាក់';
const String purchasedDateLabelKhmer = 'កាលបរិច្ឆេទ';
const String purchasedRemarksLabelKhmer = 'កំណត់ចំណាំ';

enum PurchasedMenuType { movies, memberships }

String formatPurchasedAmount(double? v) {
  if (v == null) return '0';
  if (v == v.roundToDouble()) return v.toInt().toString();
  return v.toStringAsFixed(2);
}

class PurchasedScaffoldShell extends StatelessWidget {
  const PurchasedScaffoldShell({
    super.key,
    required this.activeType,
    required this.child,
  });

  final PurchasedMenuType activeType;
  final Widget child;

  void _onBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBackBar(
              title: purchasedTitleKhmer,
              onBack: () => _onBack(context),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenHorizontal,
                AppSpacing.sm,
                AppSpacing.screenHorizontal,
                AppSpacing.xs,
              ),
              child: _PurchasedTypeMenu(activeType: activeType),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}

class _PurchasedTypeMenu extends StatelessWidget {
  const _PurchasedTypeMenu({required this.activeType});

  final PurchasedMenuType activeType;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _MenuButton(
              label: 'បានទិញ',
              isActive: activeType == PurchasedMenuType.movies,
              onTap: () => context.go(AppRoutes.purchased),
            ),
          ),
          Expanded(
            child: _MenuButton(
              label: 'សមាជិក',
              isActive: activeType == PurchasedMenuType.memberships,
              onTap: () => context.go(AppRoutes.purchasedMembership),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton({
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: isActive ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isActive
              ? AppColors.navGold.withValues(alpha: 0.18)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive
                ? AppColors.navGold
                : Colors.transparent,
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isActive ? AppColors.navGold : AppColors.textSecondary,
            fontSize: 15,
            fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class PurchasedInfoTable extends StatelessWidget {
  const PurchasedInfoTable({
    super.key,
    required this.id,
    required this.amount,
    required this.purchaseDate,
    this.remarks,
  });

  final String id;
  final String amount;
  final String purchaseDate;
  final String? remarks;

  static const TextStyle _col1KeyStyle = TextStyle(
    color: AppColors.textTertiary,
    fontSize: 13,
  );
  static const TextStyle _valueStyle = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 14,
    height: 1.35,
  );

  static const Map<int, TableColumnWidth> _columnWidths = {
    0: FlexColumnWidth(1),
    1: FlexColumnWidth(2),
  };

  @override
  Widget build(BuildContext context) {
    final showRemarks = remarks != null && remarks!.trim().isNotEmpty;
    final rows = <TableRow>[
      TableRow(
        children: [
          _cell('ID: $id', _valueStyle, bottom: 4),
          _cell('$purchasedAmountLabelKhmer: $amount', _valueStyle, bottom: 4),
        ],
      ),
      TableRow(
        children: [
          _cell(
            purchasedDateLabelKhmer,
            _col1KeyStyle,
            bottom: showRemarks ? 4 : 0,
          ),
          _cell(
            purchaseDate,
            _valueStyle,
            bottom: showRemarks ? 4 : 0,
          ),
        ],
      ),
    ];

    if (showRemarks) {
      rows.add(
        TableRow(
          children: [
            _cell(purchasedRemarksLabelKhmer, _col1KeyStyle, bottom: 0),
            _cell(remarks!, _valueStyle, bottom: 0),
          ],
        ),
      );
    }

    return Table(
      columnWidths: _columnWidths,
      defaultVerticalAlignment: TableCellVerticalAlignment.top,
      children: rows,
    );
  }

  static Widget _cell(String text, TextStyle style, {required double bottom}) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottom, right: 8),
      child: Text(text, style: style),
    );
  }
}
