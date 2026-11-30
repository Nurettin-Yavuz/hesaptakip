import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Craft finansal tutar gösterimi:
/// Parçalı tipografi (sembol + kalın tam sayı + sönük kuruş) ve Tabular Figures.
class AmountText extends StatelessWidget {
  final double amount;
  final double fontSize;
  final Color? color;
  final bool hideAmount;
  final bool showDecimals;
  final FontWeight integerWeight;

  const AmountText({
    super.key,
    required this.amount,
    this.fontSize = 15,
    this.color,
    this.hideAmount = false,
    this.showDecimals = true,
    this.integerWeight = FontWeight.w700,
  });

  static final NumberFormat _formatter = NumberFormat.currency(
    locale: 'tr_TR',
    symbol: '',
    decimalDigits: 2,
  );

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final primaryColor = color ?? tokens.textPrimary;
    final subtleColor = primaryColor.withValues(alpha: 0.58);

    if (hideAmount) {
      return Text(
        '₺ ••••',
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: integerWeight,
          color: primaryColor,
          letterSpacing: -0.3,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }

    final isNegative = amount < 0;
    final formatted = _formatter.format(amount.abs()).trim();
    final parts = formatted.split(',');
    final integerPart = parts[0];
    final decimalPart = parts.length > 1 ? ',${parts[1]}' : ',00';

    return Text.rich(
      TextSpan(
        style: TextStyle(
          fontFeatures: const [FontFeature.tabularFigures()],
          color: primaryColor,
        ),
        children: [
          if (isNegative)
            TextSpan(
              text: '-',
              style: TextStyle(
                fontSize: fontSize * 0.85,
                fontWeight: integerWeight,
                color: primaryColor,
              ),
            ),
          TextSpan(
            text: '₺',
            style: TextStyle(
              fontSize: fontSize * 0.65,
              fontWeight: FontWeight.w500,
              color: subtleColor,
            ),
          ),
          TextSpan(
            text: integerPart,
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: integerWeight,
              letterSpacing: fontSize >= 24 ? -0.8 : -0.4,
              color: primaryColor,
            ),
          ),
          if (showDecimals)
            TextSpan(
              text: decimalPart,
              style: TextStyle(
                fontSize: fontSize * 0.65,
                fontWeight: FontWeight.w500,
                color: subtleColor,
              ),
            ),
        ],
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }
}
