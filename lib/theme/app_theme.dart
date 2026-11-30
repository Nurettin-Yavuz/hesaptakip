import 'package:flutter/material.dart';

/// 4/8dp ritimli boşluk tokenları
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Eşmerkezli köşe yarıçapları
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double pill = 999;
}

/// 60-30-10 renk oranlı, Açık (Paper & Bone) ve Koyu (Obsidian & Titanium) tema tokenları
@immutable
class AppColorTokens extends ThemeExtension<AppColorTokens> {
  final Color background;
  final Color surface;
  final Color surfaceElevated;
  final Color border;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color accent;
  final Color accentSubtle;
  final Color cardTone;
  final Color cardToneSubtle;
  final Color debitTone;
  final Color debitToneSubtle;
  final Color cashTone;
  final Color cashToneSubtle;
  final Color danger;
  final Color dangerSubtle;
  final Color warning;
  final Color warningSubtle;

  const AppColorTokens({
    required this.background,
    required this.surface,
    required this.surfaceElevated,
    required this.border,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.accent,
    required this.accentSubtle,
    required this.cardTone,
    required this.cardToneSubtle,
    required this.debitTone,
    required this.debitToneSubtle,
    required this.cashTone,
    required this.cashToneSubtle,
    required this.danger,
    required this.dangerSubtle,
    required this.warning,
    required this.warningSubtle,
  });

  /// Açık Mod: Swiss Minimal (Paper & Bone + Hermès Terracotta)
  static const light = AppColorTokens(
    background: Color(0xFFF7F7F9),
    surface: Color(0xFFFFFFFF),
    surfaceElevated: Color(0xFFF0F0F4),
    border: Color(0x14000000),
    divider: Color(0x0F000000),
    textPrimary: Color(0xFF111114),
    textSecondary: Color(0xFF555562),
    textMuted: Color(0xFF71717E),
    accent: Color(0xFFEA580C),
    accentSubtle: Color(0x14EA580C),
    cardTone: Color(0xFF0284C7),
    cardToneSubtle: Color(0x140284C7),
    debitTone: Color(0xFFD97706),
    debitToneSubtle: Color(0x14D97706),
    cashTone: Color(0xFF059669),
    cashToneSubtle: Color(0x14059669),
    danger: Color(0xFFDC2626),
    dangerSubtle: Color(0x14DC2626),
    warning: Color(0xFFD97706),
    warningSubtle: Color(0x14D97706),
  );

  /// Koyu Mod: Obsidian & Titanium (True Mat Obsidian + Hermès Orange)
  static const dark = AppColorTokens(
    background: Color(0xFF0A0A0C),
    surface: Color(0xFF141418),
    surfaceElevated: Color(0xFF1C1C22),
    border: Color(0x14FFFFFF),
    divider: Color(0x10FFFFFF),
    textPrimary: Color(0xFFF4F4F6),
    textSecondary: Color(0xFFA0A0AE),
    textMuted: Color(0xFF767684),
    accent: Color(0xFFF97316),
    accentSubtle: Color(0x1FF97316),
    cardTone: Color(0xFF38BDF8),
    cardToneSubtle: Color(0x1A38BDF8),
    debitTone: Color(0xFFF59E0B),
    debitToneSubtle: Color(0x1AF59E0B),
    cashTone: Color(0xFF10B981),
    cashToneSubtle: Color(0x1A10B981),
    danger: Color(0xFFEF4444),
    dangerSubtle: Color(0x1AEF4444),
    warning: Color(0xFFF59E0B),
    warningSubtle: Color(0x1AF59E0B),
  );

  @override
  AppColorTokens copyWith({
    Color? background,
    Color? surface,
    Color? surfaceElevated,
    Color? border,
    Color? divider,
    Color? textPrimary,
    Color? textSecondary,
    Color? textMuted,
    Color? accent,
    Color? accentSubtle,
    Color? cardTone,
    Color? cardToneSubtle,
    Color? debitTone,
    Color? debitToneSubtle,
    Color? cashTone,
    Color? cashToneSubtle,
    Color? danger,
    Color? dangerSubtle,
    Color? warning,
    Color? warningSubtle,
  }) {
    return AppColorTokens(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      border: border ?? this.border,
      divider: divider ?? this.divider,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textMuted: textMuted ?? this.textMuted,
      accent: accent ?? this.accent,
      accentSubtle: accentSubtle ?? this.accentSubtle,
      cardTone: cardTone ?? this.cardTone,
      cardToneSubtle: cardToneSubtle ?? this.cardToneSubtle,
      debitTone: debitTone ?? this.debitTone,
      debitToneSubtle: debitToneSubtle ?? this.debitToneSubtle,
      cashTone: cashTone ?? this.cashTone,
      cashToneSubtle: cashToneSubtle ?? this.cashToneSubtle,
      danger: danger ?? this.danger,
      dangerSubtle: dangerSubtle ?? this.dangerSubtle,
      warning: warning ?? this.warning,
      warningSubtle: warningSubtle ?? this.warningSubtle,
    );
  }

  @override
  AppColorTokens lerp(ThemeExtension<AppColorTokens>? other, double t) {
    if (other is! AppColorTokens) return this;
    return AppColorTokens(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      border: Color.lerp(border, other.border, t)!,
      divider: Color.lerp(divider, other.divider, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentSubtle: Color.lerp(accentSubtle, other.accentSubtle, t)!,
      cardTone: Color.lerp(cardTone, other.cardTone, t)!,
      cardToneSubtle: Color.lerp(cardToneSubtle, other.cardToneSubtle, t)!,
      debitTone: Color.lerp(debitTone, other.debitTone, t)!,
      debitToneSubtle: Color.lerp(debitToneSubtle, other.debitToneSubtle, t)!,
      cashTone: Color.lerp(cashTone, other.cashTone, t)!,
      cashToneSubtle: Color.lerp(cashToneSubtle, other.cashToneSubtle, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerSubtle: Color.lerp(dangerSubtle, other.dangerSubtle, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      warningSubtle: Color.lerp(warningSubtle, other.warningSubtle, t)!,
    );
  }
}

extension AppThemeContext on BuildContext {
  AppColorTokens get tokens =>
      Theme.of(this).extension<AppColorTokens>() ?? AppColorTokens.light;

  bool get reduceMotion => MediaQuery.disableAnimationsOf(this);
}

abstract final class AppTheme {
  static ThemeData get lightTheme => _buildTheme(Brightness.light, AppColorTokens.light);
  static ThemeData get darkTheme => _buildTheme(Brightness.dark, AppColorTokens.dark);

  static ThemeData _buildTheme(Brightness brightness, AppColorTokens tokens) {
    final isDark = brightness == Brightness.dark;
    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: tokens.accent,
      onPrimary: Colors.white,
      secondary: tokens.cardTone,
      onSecondary: Colors.white,
      error: tokens.danger,
      onError: Colors.white,
      surface: tokens.surface,
      onSurface: tokens.textPrimary,
      outline: tokens.border,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: tokens.background,
      canvasColor: tokens.background,
      extensions: [tokens],
      appBarTheme: AppBarTheme(
        backgroundColor: tokens.background,
        foregroundColor: tokens.textPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: tokens.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.6,
        ),
      ),
      dividerTheme: DividerThemeData(
        color: tokens.divider,
        thickness: 0.7,
        space: 1,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: tokens.surface,
        labelStyle: TextStyle(
          color: tokens.textSecondary,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        hintStyle: TextStyle(
          color: tokens.textMuted,
          fontSize: 13,
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.border, width: 0.8),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.border, width: 0.8),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.accent, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: tokens.danger, width: 1.0),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: tokens.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(44, 46),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: tokens.textSecondary,
          minimumSize: const Size(44, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.xl),
          side: BorderSide(color: tokens.border, width: 0.8),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: tokens.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
          side: BorderSide(color: tokens.border, width: 0.8),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: isDark ? tokens.surfaceElevated : tokens.textPrimary,
        contentTextStyle: TextStyle(
          color: isDark ? tokens.textPrimary : Colors.white,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return tokens.textMuted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return tokens.accent;
          return tokens.surfaceElevated;
        }),
        trackOutlineColor: WidgetStateProperty.all(tokens.border),
      ),
    );
  }
}

/// Editoryal üst başlık (Eyebrow) yardımcı metin stili
TextStyle eyebrowStyle(AppColorTokens tokens) => TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w600,
      letterSpacing: 1.2,
      color: tokens.textSecondary,
    );
