import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../controllers/transaction_controller.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import '../widgets/budget_overview_card.dart';
import '../widgets/daily_pulse_strip.dart';
import '../widgets/expense_row.dart';
import '../widgets/month_strip.dart';

class ExpensesTab extends StatelessWidget {
  final TransactionController controller;
  final TextEditingController searchController;
  final double horizontalGutter;
  final VoidCallback onEditLimit;
  final VoidCallback? onAddIncome;
  final void Function([TransactionItem? item]) onOpenEditor;

  const ExpensesTab({
    super.key,
    required this.controller,
    required this.searchController,
    required this.horizontalGutter,
    required this.onEditLimit,
    this.onAddIncome,
    required this.onOpenEditor,
  });

  void _openCategorySheet(BuildContext context) {
    final tokens = context.tokens;
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('KATEGORİ FİLTRESİ', style: eyebrowStyle(tokens)),
              const SizedBox(height: 10),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      title: Text(
                        'Tüm Kategoriler',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: controller.selectedCategoryFilter == null
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: controller.selectedCategoryFilter == null
                              ? tokens.accent
                              : tokens.textPrimary,
                        ),
                      ),
                      trailing: controller.selectedCategoryFilter == null
                          ? Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(
                                color: tokens.accent,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.setCategoryFilter(null);
                        Navigator.pop(ctx);
                      },
                    ),
                    const Divider(height: 1),
                    ...ExpenseCategory.values.map((cat) {
                      final selected = controller.selectedCategoryFilter == cat;
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(
                          cat.title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected ? tokens.accent : tokens.textPrimary,
                          ),
                        ),
                        trailing: selected
                            ? Container(
                                width: 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  color: tokens.accent,
                                  shape: BoxShape.circle,
                                ),
                              )
                            : null,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          controller.setCategoryFilter(cat);
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final summary = controller.summary;
    final transactions = controller.filteredTransactions;
    final hideAmounts = controller.settings.hideSensitiveAmounts;
    final currencySymbol = controller.settings.currencySymbol;
    final selectedCat = controller.selectedCategoryFilter;

    return CustomScrollView(
      key: const PageStorageKey<String>('expenses_tab_scroll'),
      slivers: [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(horizontalGutter, 4, horizontalGutter, 0),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                MonthStrip(
                  selectedMonth: controller.selectedMonth,
                  availableMonths: controller.availableMonths,
                  onMonthChanged: controller.setSelectedMonth,
                  onPrevious: controller.previousMonth,
                  onNext: controller.nextMonth,
                ),
                const SizedBox(height: AppSpacing.md),
                BudgetOverviewCard(
                  summary: summary,
                  onEditLimit: onEditLimit,
                  onAddIncome: onAddIncome,
                  hideAmounts: hideAmounts,
                  currencySymbol: currencySymbol,
                  cutOffDate: controller.currentCutOffDate,
                  paymentDueDate: controller.currentPaymentDueDate,
                  daysUntilPaymentDue: controller.daysUntilCurrentPaymentDue,
                ),
                const SizedBox(height: AppSpacing.md),
                DailyPulseStrip(
                  dailyMap: controller.dailyExpenditureMap,
                  daysInMonth: summary.daysInMonth,
                  currentDay: summary.currentDay,
                  selectedDay: controller.selectedDayFilter,
                  onSelectDay: controller.setSelectedDayFilter,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Minimalist arama çubuğu
                TextField(
                  controller: searchController,
                  onChanged: controller.setSearchQuery,
                  decoration: InputDecoration(
                    hintText: 'Başlık, kart, kategori veya not ara...',
                    prefixIcon: Icon(Icons.search_rounded, size: 19, color: tokens.textMuted),
                    suffixIcon: searchController.text.isNotEmpty
                        ? IconButton(
                            tooltip: 'Aramayı temizle',
                            icon: Icon(Icons.close_rounded, size: 18, color: tokens.textSecondary),
                            onPressed: () {
                              searchController.clear();
                              controller.setSearchQuery('');
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),

                // Yatay filtre şeridi
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      _FilterPill(
                        label: 'Tümü (${controller.currentMonthTransactions.length})',
                        selected: controller.selectedFilter == FilterPaymentType.all,
                        onTap: () => controller.setFilter(FilterPaymentType.all),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Gelirler (${controller.currentMonthIncomes.length})',
                        dotColor: tokens.cashTone,
                        selected: controller.selectedFilter == FilterPaymentType.income,
                        onTap: () => controller.setFilter(FilterPaymentType.income),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Kredi Kartı',
                        dotColor: tokens.cardTone,
                        selected: controller.selectedFilter == FilterPaymentType.creditCard,
                        onTap: () => controller.setFilter(FilterPaymentType.creditCard),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Banka Kartı',
                        dotColor: tokens.debitTone,
                        selected: controller.selectedFilter == FilterPaymentType.debitCard,
                        onTap: () => controller.setFilter(FilterPaymentType.debitCard),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Nakit',
                        dotColor: tokens.cashTone,
                        selected: controller.selectedFilter == FilterPaymentType.cash,
                        onTap: () => controller.setFilter(FilterPaymentType.cash),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: selectedCat != null ? selectedCat.title : 'Kategori',
                        selected: selectedCat != null,
                        onTap: () => _openCategorySheet(context),
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Sabitler (${controller.recurringTransactions.length})',
                        dotColor: tokens.warning,
                        selected: controller.showOnlyRecurring,
                        onTap: controller.toggleOnlyRecurring,
                      ),
                      const SizedBox(width: 6),
                      _FilterPill(
                        label: 'Taksitli (${controller.installmentTransactions.length})',
                        selected: controller.showOnlyInstallments,
                        onTap: controller.toggleOnlyInstallments,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),

                // Liste üst başlığı
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('HARCAMA KAYITLARI', style: eyebrowStyle(tokens)),
                    Text(
                      '${transactions.length} işlem',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: tokens.textMuted,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
            ),
          ),
        ),

        // Harcama listesi (tek yüzeyli, saç teli ayraçlı — iç içe kartsız)
        if (transactions.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalGutter, vertical: 32),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.receipt_long_outlined, size: 32, color: tokens.textMuted),
                    const SizedBox(height: 12),
                    Text(
                      'Henüz harcama kaydı yok',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: tokens.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Bu dönem için sağ alttaki butondan yeni harcama ekleyerek takibe başlayabilirsiniz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          )
        else
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: horizontalGutter),
            sliver: SliverList.builder(
              itemCount: transactions.length,
              itemBuilder: (context, index) {
                final item = transactions[index];
                final isFirst = index == 0;
                final isLast = index == transactions.length - 1;
                final borderRadius = BorderRadius.vertical(
                  top: isFirst ? const Radius.circular(AppRadius.lg) : Radius.zero,
                  bottom: isLast ? const Radius.circular(AppRadius.lg) : Radius.zero,
                );

                return DecoratedBox(
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: borderRadius,
                    border: Border(
                      left: BorderSide(color: tokens.border, width: 0.8),
                      right: BorderSide(color: tokens.border, width: 0.8),
                      top: isFirst
                          ? BorderSide(color: tokens.border, width: 0.8)
                          : BorderSide.none,
                      bottom: isLast
                          ? BorderSide(color: tokens.border, width: 0.8)
                          : BorderSide.none,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: borderRadius,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExpenseRow(
                          index: index,
                          item: item,
                          hideAmounts: hideAmounts,
                          currencySymbol: currencySymbol,
                          onTap: () => onOpenEditor(item),
                          onDelete: () => controller.deleteTransaction(item.id),
                          onDeleteSeries: item.installmentCount > 1 && item.installmentGroupId != null
                              ? () => controller.deleteInstallmentGroup(item.installmentGroupId!)
                              : item.isRecurring
                                  ? () => controller.stopRecurringSeries(item)
                                  : null,
                        ),
                        if (!isLast) const Divider(height: 1, indent: 34),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

        const SliverToBoxAdapter(child: SizedBox(height: 96)),
      ],
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final Color? dotColor;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    this.dotColor,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Material(
      color: selected ? tokens.accent : tokens.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? tokens.accent : tokens.border,
              width: 0.8,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (dotColor != null) ...[
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: selected ? Colors.white : dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? Colors.white : tokens.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
