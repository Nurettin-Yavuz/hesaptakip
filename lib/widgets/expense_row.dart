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
  final bool hideAmounts;
  final int index;

  const ExpenseRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
    this.hideAmounts = false,
    this.index = 0,
  });

  @override
  State<ExpenseRow> createState() => _ExpenseRowState();
}

class _ExpenseRowState extends State<ExpenseRow> {
  bool _pressed = false;

  static final DateFormat _dateFormat = DateFormat('d MMM, HH:mm', 'tr_TR');

  Future<bool?> _confirmDelete(BuildContext context) {
    final tokens = context.tokens;
    return showDialog<bool>(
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
          '"${widget.item.title}" kaydını silmek istediğinizden emin misiniz?',
          style: TextStyle(fontSize: 13, color: tokens.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () {
              HapticFeedback.lightImpact();
              Navigator.pop(ctx, false);
            },
            child: const Text('Vazgeç'),
          ),
          ElevatedButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              Navigator.pop(ctx, true);
            },
            style: ElevatedButton.styleFrom(backgroundColor: tokens.danger),
            child: const Text('Sil'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final item = widget.item;
    final dotColor = switch (item.paymentType) {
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
          widget.onDelete();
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
                      color: tokens.textPrimary,
                      hideAmount: widget.hideAmounts,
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
      item.category.title,
      sourceLabel,
      _dateFormat.format(item.date),
    ];
    if (item.installmentCount > 1) {
      parts.add('${item.installmentCount} Taksit');
    }
    return parts.join(' • ');
  }
}
