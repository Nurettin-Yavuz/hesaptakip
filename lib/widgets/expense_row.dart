import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../models/transaction_item.dart';
import '../theme/app_theme.dart';
import 'amount_text.dart';

/// Things 3 / Linear tarzı kutusuz, editoryal harcama satırı.
/// Renkli daire içinde ikon klişesi yerine 6dp mikro durum noktası ve tipografik hiyerarşi kullanır.
class ExpenseRow extends StatefulWidget {
  final TransactionItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  final VoidCallback? onDeleteSeries;
  final bool hideAmounts;
  final int index;
  final String currencySymbol;

  const ExpenseRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
    this.onDeleteSeries,
    this.hideAmounts = false,
    this.index = 0,
    this.currencySymbol = '₺',
  });

  @override
  State<ExpenseRow> createState() => _ExpenseRowState();
}

class _ExpenseRowState extends State<ExpenseRow> {
  bool _pressed = false;

  static final DateFormat _dateFormat = DateFormat('d MMM, HH:mm', 'tr_TR');

  bool _deleteEntireSeries = false;

  Future<bool?> _confirmDelete(BuildContext context) async {
    final tokens = context.tokens;
    final item = widget.item;
    final isInstallmentSeries =
        item.installmentCount > 1 && item.installmentGroupId != null && widget.onDeleteSeries != null;
    final isRecurringSeries = item.isRecurring && widget.onDeleteSeries != null;
    _deleteEntireSeries = false;

    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          'Harcamayı Sil',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.4,
            color: tokens.textPrimary,
          ),
        ),
        content: Text(
          isInstallmentSeries
              ? '"${item.title}" (${item.installmentIndex}/${item.installmentCount} Taksit) için yalnızca bu taksiti mi yoksa tüm taksit planını mı silmek istiyorsunuz?'
              : isRecurringSeries
                  ? '"${item.title}" düzenli bir ödeme. Yalnızca bu ayı mı silmek yoksa gelecek aylara yansımasını da durdurmak mı istiyorsunuz?'
                  : '"${item.title}" kaydını silmek istediğinizden emin misiniz?',
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, 'cancel');
            },
            child: const Text('Vazgeç'),
          ),
          if (isInstallmentSeries || isRecurringSeries)
            TextButton(
              onPressed: () {
                HapticFeedback.mediumImpact();
                Navigator.pop(ctx, 'single');
              },
              child: Text(
                isInstallmentSeries ? 'Sadece Bu Taksit' : 'Sadece Bu Ay',
                style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.w600),
              ),
            ),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx, (isInstallmentSeries || isRecurringSeries) ? 'series' : 'single');
            },
            style: ElevatedButton.styleFrom(backgroundColor: tokens.danger),
            child: Text(
              isInstallmentSeries
                  ? 'Tüm Taksitler'
                  : isRecurringSeries
                      ? 'Seriyi Durdur'
                      : 'Sil',
            ),
          ),
        ],
      ),
    );

    if (result == 'series') {
      _deleteEntireSeries = true;
      return true;
    }
    return result == 'single';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final item = widget.item;
    final dotColor = item.isIncome
        ? tokens.cashTone
        : switch (item.paymentType) {
            PaymentType.creditCard => tokens.cardTone,
            PaymentType.debitCard => tokens.debitTone,
            PaymentType.cash => tokens.cashTone,
          };
    final sourceLabel =
        item.cardName?.isNotEmpty == true ? item.cardName! : item.paymentType.displayName;

    final rowContent = RepaintBoundary(
      child: Dismissible(
        key: ValueKey<String>(item.id),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirmDelete(context),
        onDismissed: (_) {
          HapticFeedback.mediumImpact();
          if (_deleteEntireSeries && widget.onDeleteSeries != null) {
            widget.onDeleteSeries!();
          } else {
            widget.onDelete();
          }
        },
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 20),
          color: tokens.dangerSubtle,
          child: Icon(Icons.delete_outline_rounded, color: tokens.danger, size: 20),
        ),
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1.0,
          duration: context.reduceMotion
              ? Duration.zero
              : const Duration(milliseconds: 90),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: () {
                HapticFeedback.lightImpact();
                widget.onTap();
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // 6dp mikro durum noktası (Kredi Kartı / Nakit)
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Başlık ve editoryal meta satırı
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  item.title,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: -0.25,
                                    color: tokens.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (item.isRecurring) ...[
                                const SizedBox(width: 6),
                                Icon(
                                  Icons.autorenew_rounded,
                                  size: 13,
                                  color: tokens.warning,
                                  semanticLabel: 'Düzenli ödeme',
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            _buildMetaText(item, sourceLabel),
                            style: TextStyle(
                              fontSize: 12,
                              color: tokens.textSecondary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Sağda hizalı Tabular Tutar
                    AmountText(
                      amount: item.amount,
                      fontSize: 15,
                      color: item.isIncome ? tokens.cashTone : tokens.textPrimary,
                      hideAmount: widget.hideAmounts,
                      currencySymbol: widget.currencySymbol,
                      showPlusSign: item.isIncome,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (context.reduceMotion) return rowContent;

    final staggerMs = 190 + (widget.index.clamp(0, 8) * 28);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: staggerMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 10 * (1 - value)),
          child: child,
        ),
      ),
      child: rowContent,
    );
  }

  String _buildMetaText(TransactionItem item, String sourceLabel) {
    final parts = <String>[
      item.isIncome ? 'Gelir' : item.category.title,
      sourceLabel,
      _dateFormat.format(item.date),
    ];
    if (!item.isIncome && item.installmentCount > 1) {
      parts.add('${item.installmentIndex}/${item.installmentCount} Taksit');
    }
    return parts.join(' • ');
  }
}
