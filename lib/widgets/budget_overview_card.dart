import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import 'amount_text.dart';

/// Tek yüzeyli, saç teli kenarlıklı (0.8dp), iç içe kartsız ana bütçe & 3'lü ödeme oranı kartı.
class BudgetOverviewCard extends StatelessWidget {
  final BudgetSummary summary;
  final VoidCallback onEditLimit;
  final VoidCallback? onAddIncome;
  final bool hideAmounts;
  final String currencySymbol;
  final DateTime? cutOffDate;
  final DateTime? paymentDueDate;
  final int? daysUntilPaymentDue;

  static final DateFormat _shortDateFormat = DateFormat('d MMM', 'tr_TR');

  const BudgetOverviewCard({
    super.key,
    required this.summary,
    required this.onEditLimit,
    this.onAddIncome,
    this.hideAmounts = false,
    this.currencySymbol = '₺',
    this.cutOffDate,
    this.paymentDueDate,
    this.daysUntilPaymentDue,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final isOverBudget = summary.remainingBudget < 0;
    final momChange = summary.monthOverMonthChangePercent;
    final hasMom = summary.previousMonthTotal > 0;
    final total = summary.grandTotal;
    final creditRatio = total > 0 ? (summary.creditCardTotal / total).clamp(0.0, 1.0) : 0.0;
    final debitRatio = total > 0 ? (summary.debitCardTotal / total).clamp(0.0, 1.0) : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: tokens.border, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Üst satır: Eyebrow + Limit düzenle
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'TOPLAM HARCAMA',
                  style: eyebrowStyle(tokens),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              if (summary.useFixedBudget)
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onEditLimit();
                  },
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Limit',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: tokens.textSecondary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        AmountText(
                          amount: summary.effectiveBudget,
                          fontSize: 12,
                          color: tokens.textPrimary,
                          hideAmount: hideAmounts,
                          showDecimals: false,
                          integerWeight: FontWeight.w700,
                          currencySymbol: currencySymbol,
                        ),
                        const SizedBox(width: 3),
                        Icon(Icons.edit_outlined, size: 13, color: tokens.accent),
                      ],
                    ),
                  ),
                )
              else if (onAddIncome != null)
                InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    onAddIncome!();
                  },
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: tokens.cashToneSubtle,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 14, color: tokens.cashTone),
                        const SizedBox(width: 3),
                        Text(
                          'Gelir Ekle',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: tokens.cashTone,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),

          // Ana tutar + MoM değişim göstergesi
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: AmountText(
                  amount: summary.grandTotal,
                  fontSize: 32,
                  color: tokens.textPrimary,
                  hideAmount: hideAmounts,
                  animate: true,
                  currencySymbol: currencySymbol,
                ),
              ),
              if (hasMom && !hideAmounts)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: momChange > 0 ? tokens.dangerSubtle : tokens.cashToneSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text(
                    '${momChange > 0 ? '+' : ''}${momChange.toStringAsFixed(0)}% geçen ay',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: momChange > 0 ? tokens.danger : tokens.cashTone,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),

          // Kalan / Aşım özeti + eklenen gelir bilgisi
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isOverBudget
                        ? (summary.useFixedBudget ? 'Bütçe aşımı: ' : 'Bakiye açığı: ')
                        : (summary.useFixedBudget ? 'Kalan bütçe: ' : 'Kalan bakiye: '),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: isOverBudget ? tokens.danger : tokens.textSecondary,
                    ),
                  ),
                  AmountText(
                    amount: summary.remainingBudget.abs(),
                    fontSize: 12,
                    color: isOverBudget ? tokens.danger : tokens.textPrimary,
                    hideAmount: hideAmounts,
                    showDecimals: false,
                    currencySymbol: currencySymbol,
                  ),
                ],
              ),
              if (summary.incomeTotal > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: tokens.cashToneSubtle,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AmountText(
                        amount: summary.incomeTotal,
                        fontSize: 11,
                        color: tokens.cashTone,
                        hideAmount: hideAmounts,
                        showDecimals: false,
                        currencySymbol: currencySymbol,
                        showPlusSign: true,
                      ),
                      Text(
                        ' gelir',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: tokens.cashTone,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // 120 FPS Akıcı 3-Segmentli CustomPainter Oran & Bütçe Çubuğu
          RepaintBoundary(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: summary.budgetUsageRatio),
              duration: context.reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 420),
              curve: Curves.easeOutCubic,
              builder: (context, animatedUsage, _) {
                return SizedBox(
                  height: 6,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _SegmentedRatioBarPainter(
                      creditRatio: creditRatio,
                      debitRatio: debitRatio,
                      usageRatio: animatedUsage,
                      trackColor: tokens.surfaceElevated,
                      cardColor: tokens.cardTone,
                      debitColor: tokens.debitTone,
                      cashColor: tokens.cashTone,
                      dangerColor: tokens.danger,
                      isOverBudget: isOverBudget,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // Kredi Kartı / Banka Kartı / Nakit 3'lü kırılımı
          Row(
            children: [
              Expanded(
                child: _BreakdownStat(
                  dotColor: tokens.cardTone,
                  label: 'Kredi',
                  amount: summary.creditCardTotal,
                  ratioPercent: summary.creditCardRatio,
                  hideAmounts: hideAmounts,
                  currencySymbol: currencySymbol,
                ),
              ),
              Container(width: 0.8, height: 28, color: tokens.divider),
              const SizedBox(width: 10),
              Expanded(
                child: _BreakdownStat(
                  dotColor: tokens.debitTone,
                  label: 'Banka',
                  amount: summary.debitCardTotal,
                  ratioPercent: summary.debitCardRatio,
                  hideAmounts: hideAmounts,
                  currencySymbol: currencySymbol,
                ),
              ),
              Container(width: 0.8, height: 28, color: tokens.divider),
              const SizedBox(width: 10),
              Expanded(
                child: _BreakdownStat(
                  dotColor: tokens.cashTone,
                  label: 'Nakit',
                  amount: summary.cashTotal,
                  ratioPercent: summary.cashRatio,
                  hideAmounts: hideAmounts,
                  currencySymbol: currencySymbol,
                ),
              ),
            ],
          ),

          if (cutOffDate != null && paymentDueDate != null) ...[
            const SizedBox(height: 14),
            Divider(height: 1, thickness: 0.7, color: tokens.divider),
            const SizedBox(height: 11),
            Row(
              children: [
                Icon(
                  Icons.event_note_outlined,
                  size: 14,
                  color: tokens.textMuted,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Kesim: ${_shortDateFormat.format(cutOffDate!)} • Son Ödeme: ${_shortDateFormat.format(paymentDueDate!)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: tokens.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (daysUntilPaymentDue != null) ...[
                  const SizedBox(width: 8),
                  _DueCountdownBadge(daysLeft: daysUntilPaymentDue!),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DueCountdownBadge extends StatelessWidget {
  final int daysLeft;

  const _DueCountdownBadge({required this.daysLeft});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final String label;
    final Color fg;
    final Color bg;

    if (daysLeft < 0) {
      label = '${daysLeft.abs()} gün geçti';
      fg = tokens.danger;
      bg = tokens.dangerSubtle;
    } else if (daysLeft == 0) {
      label = 'Bugün';
      fg = tokens.danger;
      bg = tokens.dangerSubtle;
    } else if (daysLeft <= 3) {
      label = '$daysLeft gün kaldı';
      fg = tokens.warning;
      bg = tokens.warningSubtle;
    } else {
      label = '$daysLeft gün kaldı';
      fg = tokens.textSecondary;
      bg = tokens.surfaceElevated;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: fg,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _BreakdownStat extends StatelessWidget {
  final Color dotColor;
  final String label;
  final double amount;
  final double ratioPercent;
  final bool hideAmounts;
  final String currencySymbol;

  const _BreakdownStat({
    required this.dotColor,
    required this.label,
    required this.amount,
    required this.ratioPercent,
    required this.hideAmounts,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 5),
            Flexible(
              child: Text(
                '$label %${ratioPercent.toStringAsFixed(0)}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: tokens.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        AmountText(
          amount: amount,
          fontSize: 13,
          color: tokens.textPrimary,
          hideAmount: hideAmounts,
          showDecimals: false,
          currencySymbol: currencySymbol,
        ),
      ],
    );
  }
}

class _SegmentedRatioBarPainter extends CustomPainter {
  final double creditRatio;
  final double debitRatio;
  final double usageRatio;
  final Color trackColor;
  final Color cardColor;
  final Color debitColor;
  final Color cashColor;
  final Color dangerColor;
  final bool isOverBudget;

  const _SegmentedRatioBarPainter({
    required this.creditRatio,
    required this.debitRatio,
    required this.usageRatio,
    required this.trackColor,
    required this.cardColor,
    required this.debitColor,
    required this.cashColor,
    required this.dangerColor,
    required this.isOverBudget,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    final trackRRect = RRect.fromRectAndRadius(Offset.zero & size, radius);
    canvas.drawRRect(trackRRect, Paint()..color = trackColor);

    if (usageRatio <= 0) return;

    if (isOverBudget) {
      final overRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        radius,
      );
      canvas.drawRRect(overRRect, Paint()..color = dangerColor);
      return;
    }

    final filledWidth = (size.width * usageRatio.clamp(0.0, 1.0)).clamp(4.0, size.width);
    final cashRatio = (1.0 - creditRatio - debitRatio).clamp(0.0, 1.0);

    final segments = <(double, Color)>[
      if (creditRatio > 0) (filledWidth * creditRatio, cardColor),
      if (debitRatio > 0) (filledWidth * debitRatio, debitColor),
      if (cashRatio > 0) (filledWidth * cashRatio, cashColor),
    ];

    canvas.save();
    canvas.clipRRect(trackRRect);

    double cursor = 0.0;
    const gap = 2.0;
    for (int i = 0; i < segments.length; i++) {
      final (segWidth, segColor) = segments[i];
      final drawWidth = (i < segments.length - 1) ? (segWidth - gap).clamp(0.0, size.width) : segWidth;
      if (drawWidth > 0) {
        canvas.drawRect(
          Rect.fromLTWH(cursor, 0, drawWidth, size.height),
          Paint()..color = segColor,
        );
      }
      cursor += segWidth;
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SegmentedRatioBarPainter oldDelegate) {
    return oldDelegate.creditRatio != creditRatio ||
        oldDelegate.debitRatio != debitRatio ||
        oldDelegate.usageRatio != usageRatio ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.cardColor != cardColor ||
        oldDelegate.debitColor != debitColor ||
        oldDelegate.cashColor != cashColor ||
        oldDelegate.dangerColor != dangerColor ||
        oldDelegate.isOverBudget != isOverBudget;
  }
}
