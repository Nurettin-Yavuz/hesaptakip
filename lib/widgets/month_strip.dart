import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Editoryal, minimal ay seçici şerit.
/// 44x44 dokunma hedefleri ve azaltılmış hareket (reduced-motion) desteği ile.
class MonthStrip extends StatelessWidget {
  final DateTime selectedMonth;
  final List<DateTime> availableMonths;
  final ValueChanged<DateTime> onMonthChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  const MonthStrip({
    super.key,
    required this.selectedMonth,
    required this.availableMonths,
    required this.onMonthChanged,
    required this.onPrevious,
    required this.onNext,
  });

  void _openMonthPicker(BuildContext context) {
    final tokens = context.tokens;
    final monthFormat = DateFormat('MMMM yyyy', 'tr_TR');

    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DÖNEM SEÇİMİ', style: eyebrowStyle(tokens)),
              const SizedBox(height: 12),
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: availableMonths.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (_, index) {
                    final m = availableMonths[index];
                    final isSelected =
                        m.year == selectedMonth.year && m.month == selectedMonth.month;
                    final label = monthFormat.format(m);
                    final capitalized =
                        label.isNotEmpty ? '${label[0].toUpperCase()}${label.substring(1)}' : label;

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                      title: Text(
                        capitalized,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                          color: isSelected ? tokens.accent : tokens.textPrimary,
                          letterSpacing: -0.2,
                        ),
                      ),
                      trailing: isSelected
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
                        onMonthChanged(m);
                        Navigator.pop(ctx);
                      },
                    );
                  },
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
    final rawLabel = DateFormat('MMMM yyyy', 'tr_TR').format(selectedMonth);
    final label = rawLabel.isNotEmpty
        ? '${rawLabel[0].toUpperCase()}${rawLabel.substring(1)}'
        : rawLabel;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _NavIconButton(
          tooltip: 'Önceki ay',
          icon: Icons.chevron_left_rounded,
          onTap: () {
            HapticFeedback.selectionClick();
            onPrevious();
          },
        ),
        InkWell(
          onTap: () {
            HapticFeedback.selectionClick();
            _openMonthPicker(context);
          },
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedSwitcher(
                  duration: context.reduceMotion
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: Text(
                    label,
                    key: ValueKey<String>(label),
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: tokens.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.keyboard_arrow_down_rounded,
                  size: 18,
                  color: tokens.textSecondary,
                ),
              ],
            ),
          ),
        ),
        _NavIconButton(
          tooltip: 'Sonraki ay',
          icon: Icons.chevron_right_rounded,
          onTap: () {
            HapticFeedback.selectionClick();
            onNext();
          },
        ),
      ],
    );
  }
}

class _NavIconButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  const _NavIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 22, color: tokens.textSecondary),
        ),
      ),
    );
  }
}
