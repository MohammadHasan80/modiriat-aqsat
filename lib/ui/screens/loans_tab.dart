import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/glass_chip.dart';
import '../../core/widgets/glass_container.dart';
import '../../state/loan_provider.dart';
import '../sheets/add_loan_sheet.dart';
import '../widgets/loan_card.dart';

/// همه وام‌ها: filter chips (همه / فعال / تکمیل‌شده) + full glass list.
class LoansTab extends StatefulWidget {
  const LoansTab({super.key});

  @override
  State<LoansTab> createState() => _LoansTabState();
}

class _LoansTabState extends State<LoansTab> {
  LoanFilter _filter = LoanFilter.all;
  OwnerScope _ownerScope = OwnerScope.all;

  static const _filters = [
    (LoanFilter.all, 'همه'),
    (LoanFilter.active, 'فعال'),
    (LoanFilter.completed, 'تکمیل شده'),
  ];

  static const _ownerScopes = [
    (OwnerScope.all, 'همه افراد', Icons.groups_outlined),
    (OwnerScope.mine, 'خودم', Icons.person_outline),
    (OwnerScope.others, 'دیگران', Icons.group_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<LoanProvider>();
    final loans = provider.loans;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                 Expanded(
                  child: Text(
                    'وام‌ها و اقساط',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                GlassIconButton(
                  icon: Icons.add_outlined,
                  iconColor: AppColors.gold,
                  glowColor: AppColors.gold,
                  onTap: () => showAddLoanSheet(context),
                  tooltip: 'افزودن وام',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                for (final (value, label) in _filters) ...[
                  GlassSelectChip(
                    label: label,
                    selected: _filter == value,
                    onTap: () => setState(() => _filter = value),
                    dense: true,
                  ),
                  const SizedBox(width: 8),
                ],
                const Spacer(),
                Text(
                  '${toFaNum(loans.length)} مورد',
                  style:  TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Text(
                  'صاحب اقساط:',
                  style:  TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final (value, label, _) in _ownerScopes)
                        GlassSelectChip(
                          label: label,
                          selected: _ownerScope == value,
                          accent: value == OwnerScope.others
                              ? AppColors.othersAccent
                              : AppColors.gold,
                          dense: true,
                          onTap: () => setState(() => _ownerScope = value),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Expanded(
            child: provider.loading
                ?  Center(
                    child: CircularProgressIndicator(
                      color: AppColors.gold,
                      strokeWidth: 2.5,
                    ),
                  )
                : loans.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(20),
                        child: EmptyState(
                          icon: Icons.wallet_outlined,
                          title: _filter == LoanFilter.completed
                              ? 'وام تکمیل‌شده‌ای ندارید'
                              : 'وامی در این فهرست نیست',
                          subtitle:
                              'با دکمه + وام جدید اضافه کنید یا فیلتر را تغییر دهید.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
                        physics: const BouncingScrollPhysics(),
                        itemCount: loans.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) => LoanCard(
                          loan: loans[index],
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
