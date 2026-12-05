import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../controllers/transaction_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/amount_text.dart';

class AnalyticsTab extends StatelessWidget {
  final TransactionController controller;
  final double horizontalGutter;

  static final DateFormat _shortDateFormat = DateFormat('d MMM', 'tr_TR');

  const AnalyticsTab({
    super.key,
    required this.controller,
    required this.horizontalGutter,
  });

  void _showAddCardDialog(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (_) => _AddCardDialog(
        currencySymbol: controller.settings.currencySymbol,
        onAdd: ({
          required String cardName,
          required String bankName,
          required double cardLimit,
          required int cutOffDay,
          required int paymentDueDay,
        }) {
          controller.addCreditCard(
            cardName: cardName,
            bankName: bankName,
            cardLimit: cardLimit,
            cutOffDay: cutOffDay,
            paymentDueDay: paymentDueDay,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final summary = controller.summary;
    final hideAmounts = controller.settings.hideSensitiveAmounts;
    final currencySymbol = controller.settings.currencySymbol;
    final topCategory = controller.topExpenseCategory;
    final peakExpense = controller.peakExpense;
    final isProjectedOver = summary.effectiveBudget > 0 &&
        summary.projectedMonthEndTotal > summary.effectiveBudget;

    return SingleChildScrollView(
      key: const PageStorageKey<String>('analytics_tab_scroll'),
      padding: EdgeInsets.fromLTRB(horizontalGutter, 8, horizontalGutter, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 1. Özet Metrikler (2x2 saç teli ızgara — iç içe kartsız)
          Text('ÖZET METRİKLER', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: tokens.border, width: 0.8),
            ),
            child: Column(
              children: [
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _KpiCell(
                          label: 'Günlük Güvenli Tavan',
                          amount: summary.dailySafeBudget,
                          hideAmounts: hideAmounts,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                      VerticalDivider(width: 1, thickness: 0.7, color: tokens.divider),
                      Expanded(
                        child: _KpiCell(
                          label: 'Ay Sonu Projeksiyon',
                          amount: summary.projectedMonthEndTotal,
                          valueColor: isProjectedOver ? tokens.danger : tokens.cashTone,
                          hideAmounts: hideAmounts,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                IntrinsicHeight(
                  child: Row(
                    children: [
                      Expanded(
                        child: _KpiCell(
                          label: 'Bu Haftaki Harcama',
                          amount: controller.thisWeekTotal,
                          hideAmounts: hideAmounts,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                      VerticalDivider(width: 1, thickness: 0.7, color: tokens.divider),
                      Expanded(
                        child: _KpiCell(
                          label: 'Aylık Sabit Yük',
                          amount: controller.recurringMonthlyTotal,
                          valueColor: tokens.warning,
                          hideAmounts: hideAmounts,
                          currencySymbol: currencySymbol,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // 2. Öne Çıkanlar
          Text('ÖNE ÇIKANLAR', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: tokens.border, width: 0.8),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'En Çok Harcanan',
                            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            topCategory != null ? topCategory.key.title : 'Veri yok',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: tokens.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (topCategory != null) ...[
                            const SizedBox(height: 4),
                            AmountText(
                              amount: topCategory.value,
                              fontSize: 13,
                              color: tokens.accent,
                              hideAmount: hideAmounts,
                              currencySymbol: currencySymbol,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  VerticalDivider(width: 1, thickness: 0.7, color: tokens.divider),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'En Yüksek Harcama',
                            style: TextStyle(fontSize: 11, color: tokens.textSecondary),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            peakExpense != null ? peakExpense.title : 'Veri yok',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.3,
                              color: tokens.textPrimary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (peakExpense != null) ...[
                            const SizedBox(height: 4),
                            AmountText(
                              amount: peakExpense.amount,
                              fontSize: 13,
                              color: tokens.danger,
                              hideAmount: hideAmounts,
                              currencySymbol: currencySymbol,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // 3. Ödeme Türü Dağılım Grafiği
          Text('ÖDEME TÜRÜ DAĞILIMI', style: eyebrowStyle(tokens)),
          const SizedBox(height: AppSpacing.sm),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: tokens.border, width: 0.8),
            ),
            child: summary.grandTotal == 0
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'Bu dönem için henüz harcama bulunmuyor.',
                        style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                      ),
                    ),
                  )
                : Column(
                    children: [
                      SizedBox(
                        height: 156,
                        child: RepaintBoundary(
                          child: PieChart(
                            duration: context.reduceMotion
                                ? Duration.zero
                                : const Duration(milliseconds: 380),
                            curve: Curves.easeOutCubic,
                            PieChartData(
                              sectionsSpace: 3,
                              centerSpaceRadius: 42,
                              sections: [
                                if (summary.creditCardTotal > 0)
                                  PieChartSectionData(
                                    color: tokens.cardTone,
                                    value: summary.creditCardTotal,
                                    title: '%${summary.creditCardRatio.toStringAsFixed(0)}',
                                    radius: 30,
                                    titleStyle: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (summary.debitCardTotal > 0)
                                  PieChartSectionData(
                                    color: tokens.debitTone,
                                    value: summary.debitCardTotal,
                                    title: '%${summary.debitCardRatio.toStringAsFixed(0)}',
                                    radius: 30,
                                    titleStyle: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                if (summary.cashTotal > 0)
                                  PieChartSectionData(
                                    color: tokens.cashTone,
                                    value: summary.cashTotal,
                                    title: '%${summary.cashRatio.toStringAsFixed(0)}',
                                    radius: 30,
                                    titleStyle: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 16,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          _ChartLegendItem(
                            dotColor: tokens.cardTone,
                            label: 'Kredi Kartı',
                            amount: summary.creditCardTotal,
                            hideAmounts: hideAmounts,
                            currencySymbol: currencySymbol,
                          ),
                          _ChartLegendItem(
                            dotColor: tokens.debitTone,
                            label: 'Banka Kartı',
                            amount: summary.debitCardTotal,
                            hideAmounts: hideAmounts,
                            currencySymbol: currencySymbol,
                          ),
                          _ChartLegendItem(
                            dotColor: tokens.cashTone,
                            label: 'Nakit',
                            amount: summary.cashTotal,
                            hideAmounts: hideAmounts,
                            currencySymbol: currencySymbol,
                          ),
                        ],
                      ),
                    ],
                  ),
          ),

          const SizedBox(height: AppSpacing.xl),

          // 4. Kredi Kartı Cüzdanı
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'KREDİ KARTI CÜZDANI (${controller.creditCards.length})',
                  style: eyebrowStyle(tokens),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              TextButton.icon(
                onPressed: () {
                  HapticFeedback.selectionClick();
                  _showAddCardDialog(context);
                },
                icon: Icon(Icons.add_rounded, size: 16, color: tokens.accent),
                label: Text(
                  'Kart Ekle',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: tokens.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.xs),
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: tokens.surface,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: tokens.border, width: 0.8),
            ),
            child: controller.creditCards.isEmpty
                ? Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      'Henüz kayıtlı kredi kartı bulunmuyor. Kart ekleyerek limit doluluk oranını takip edebilirsiniz.',
                      style: TextStyle(fontSize: 13, color: tokens.textSecondary),
                    ),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: controller.creditCards.length,
                    separatorBuilder: (_, _) => const Divider(height: 1, indent: 16, endIndent: 16),
                    itemBuilder: (context, index) {
                      final card = controller.creditCards[index];
                      final spent = controller.getSpentAmountForCard(card.cardName);
                      final remaining = (card.cardLimit - spent).clamp(0.0, double.infinity);
                      final ratio =
                          card.cardLimit > 0 ? (spent / card.cardLimit).clamp(0.0, 1.0) : 0.0;
                      final cardDates = TransactionController.statementDatesForMonth(
                        monthAnchor: controller.selectedMonth,
                        cutOffDay: card.cutOffDay,
                        paymentDueDay: card.paymentDueDay,
                      );

                      return Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        card.cardName,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.3,
                                          color: tokens.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${card.bankName} • Kesim: ${_shortDateFormat.format(cardDates.cutOffDate)} • Son Ödeme: ${_shortDateFormat.format(cardDates.paymentDueDate)}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: tokens.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Kartı sil',
                                  onPressed: () {
                                    HapticFeedback.mediumImpact();
                                    controller.deleteCreditCard(card.id);
                                  },
                                  icon: Icon(
                                    Icons.delete_outline_rounded,
                                    size: 18,
                                    color: tokens.textMuted,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Harcanan ',
                                      style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                    ),
                                    AmountText(
                                      amount: spent,
                                      fontSize: 12,
                                      color: tokens.textPrimary,
                                      hideAmount: hideAmounts,
                                      showDecimals: false,
                                      currencySymbol: currencySymbol,
                                    ),
                                  ],
                                ),
                                Row(
                                  children: [
                                    Text(
                                      'Kalan ',
                                      style: TextStyle(fontSize: 12, color: tokens.textSecondary),
                                    ),
                                    AmountText(
                                      amount: remaining,
                                      fontSize: 12,
                                      color: remaining > 0 ? tokens.cashTone : tokens.danger,
                                      hideAmount: hideAmounts,
                                      showDecimals: false,
                                      currencySymbol: currencySymbol,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.pill),
                              child: TweenAnimationBuilder<double>(
                                tween: Tween<double>(end: ratio),
                                duration: context.reduceMotion
                                    ? Duration.zero
                                    : const Duration(milliseconds: 400),
                                curve: Curves.easeOutCubic,
                                builder: (context, animatedRatio, _) => LinearProgressIndicator(
                                  value: animatedRatio,
                                  minHeight: 4,
                                  backgroundColor: tokens.surfaceElevated,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    animatedRatio > 0.85 ? tokens.danger : tokens.cardTone,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _KpiCell extends StatelessWidget {
  final String label;
  final double amount;
  final Color? valueColor;
  final bool hideAmounts;
  final String currencySymbol;

  const _KpiCell({
    required this.label,
    required this.amount,
    this.valueColor,
    required this.hideAmounts,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11.5, color: tokens.textSecondary),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          AmountText(
            amount: amount,
            fontSize: 16,
            color: valueColor ?? tokens.textPrimary,
            hideAmount: hideAmounts,
            animate: true,
            currencySymbol: currencySymbol,
          ),
        ],
      ),
    );
  }
}

class _ChartLegendItem extends StatelessWidget {
  final Color dotColor;
  final String label;
  final double amount;
  final bool hideAmounts;
  final String currencySymbol;

  const _ChartLegendItem({
    required this.dotColor,
    required this.label,
    required this.amount,
    required this.hideAmounts,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          '$label ',
          style: TextStyle(fontSize: 12, color: tokens.textSecondary),
        ),
        AmountText(
          amount: amount,
          fontSize: 12,
          color: tokens.textPrimary,
          hideAmount: hideAmounts,
          showDecimals: false,
          currencySymbol: currencySymbol,
        ),
      ],
    );
  }
}

class _AddCardDialog extends StatefulWidget {
  final String currencySymbol;
  final void Function({
    required String cardName,
    required String bankName,
    required double cardLimit,
    required int cutOffDay,
    required int paymentDueDay,
  }) onAdd;

  const _AddCardDialog({
    this.currencySymbol = '₺',
    required this.onAdd,
  });

  @override
  State<_AddCardDialog> createState() => _AddCardDialogState();
}

class _AddCardDialogState extends State<_AddCardDialog> {
  final _nameCtrl = TextEditingController();
  final _bankCtrl = TextEditingController();
  final _limitCtrl = TextEditingController();
  final _cutOffCtrl = TextEditingController(text: '15');
  final _dueCtrl = TextEditingController(text: '25');

  @override
  void dispose() {
    _nameCtrl.dispose();
    _bankCtrl.dispose();
    _limitCtrl.dispose();
    _cutOffCtrl.dispose();
    _dueCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return AlertDialog(
      title: Text(
        'Yeni Kredi Kartı',
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
          color: tokens.textPrimary,
        ),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(labelText: 'Kart Adı (Örn: Bonus Platinum)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _bankCtrl,
              decoration: const InputDecoration(labelText: 'Banka (Örn: Garanti BBVA)'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _limitCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Kart Limiti (${widget.currencySymbol})'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _cutOffCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kesim Günü'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _dueCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Son Ödeme'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Vazgeç'),
        ),
        ElevatedButton(
          onPressed: () {
            final limit = double.tryParse(_limitCtrl.text.replaceAll(',', '.')) ?? 0;
            final cutOff = int.tryParse(_cutOffCtrl.text) ?? 15;
            final due = int.tryParse(_dueCtrl.text) ?? 25;
            if (_nameCtrl.text.trim().isNotEmpty && limit > 0) {
              HapticFeedback.mediumImpact();
              widget.onAdd(
                cardName: _nameCtrl.text.trim(),
                bankName: _bankCtrl.text.trim().isEmpty ? 'Banka' : _bankCtrl.text.trim(),
                cardLimit: limit,
                cutOffDay: cutOff.clamp(1, 31),
                paymentDueDay: due.clamp(1, 31),
              );
              Navigator.pop(context);
            }
          },
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
