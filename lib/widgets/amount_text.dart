import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/app_theme.dart';

/// Craft finansal tutar gösterimi:
/// Parçalı tipografi (sembol + kalın tam sayı + sönük kuruş), Tabular Figures,
/// isteğe bağlı akıcı sayı geçişi ve gizlilik modu geçiş animasyonu.
class AmountText extends StatelessWidget {
  final double amount;
  final double fontSize;
  final Color? color;
  final bool hideAmount;
  final bool showDecimals;
  final FontWeight integerWeight;
  final bool animate;
  final String currencySymbol;
  final bool showPlusSign;

  const AmountText({
    super.key,
    required this.amount,
    this.fontSize = 15,
    this.color,
    this.hideAmount = false,
    this.showDecimals = true,
    this.integerWeight = FontWeight.w700,
    this.animate = false,
    this.currencySymbol = '₺',
    this.showPlusSign = false,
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
    final reduceMotion = context.reduceMotion;

    final Widget content;
    if (hideAmount) {
      content = Text(
        '$currencySymbol ••••',
        key: const ValueKey<bool>(true),
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: integerWeight,
          color: primaryColor,
          letterSpacing: -0.3,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    } else if (animate && !reduceMotion) {
      content = TweenAnimationBuilder<double>(
        key: const ValueKey<bool>(false),
        tween: Tween<double>(end: amount),
        duration: const Duration(milliseconds: 340),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) =>
            _buildRichAmount(animatedValue, primaryColor),
      );
    } else {
      content = KeyedSubtree(
        key: const ValueKey<bool>(false),
        child: _buildRichAmount(amount, primaryColor),
      );
    }

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 180),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: child,
      ),
      child: content,
    );
  }

  Widget _buildRichAmount(double value, Color primaryColor) {
    final subtleColor = primaryColor.withValues(alpha: 0.58);
    final isNegative = value < 0;
    final formatted = _formatter.format(value.abs()).trim();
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
            )
          else if (showPlusSign && value > 0)
            TextSpan(
              text: '+',
              style: TextStyle(
                fontSize: fontSize * 0.85,
                fontWeight: integerWeight,
                color: primaryColor,
              ),
            ),
          TextSpan(
            text: currencySymbol,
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
