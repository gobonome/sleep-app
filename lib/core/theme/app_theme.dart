import 'package:flutter/material.dart';

/// 深い藍・紫を基調とした、就寝前でも目に優しい配色。
class AppPalette {
  const AppPalette._();

  static const Color indigoDeep = Color(0xFF1A1B3A);
  static const Color indigoNight = Color(0xFF12132B);
  static const Color indigoSurface = Color(0xFF23254A);
  static const Color violetSoft = Color(0xFF7C6BB0);
  static const Color violetMuted = Color(0xFF9A8CC7);
  static const Color lavender = Color(0xFFD5CDEB);
  static const Color moonlight = Color(0xFFF3F1FA);
  static const Color starGold = Color(0xFFE0C088);
  static const Color teal = Color(0xFF6FA8A0);
  static const Color rose = Color(0xFFC98B9E);
}

class AppTheme {
  const AppTheme._();

  static const double cardRadius = 20.0;
  static const double chipRadius = 14.0;

  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final bool isDark = brightness == Brightness.dark;

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: AppPalette.violetSoft,
      brightness: brightness,
    ).copyWith(
      primary: isDark ? AppPalette.violetMuted : AppPalette.violetSoft,
      secondary: AppPalette.teal,
      surface: isDark ? AppPalette.indigoSurface : AppPalette.moonlight,
      onSurface: isDark ? AppPalette.lavender : AppPalette.indigoDeep,
    );

    final Color scaffold =
        isDark ? AppPalette.indigoNight : const Color(0xFFF7F6FC);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: scaffold,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffold,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: scheme.onSurface,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? AppPalette.indigoSurface : Colors.white,
        elevation: isDark ? 0 : 1,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
        ),
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
        iconColor: scheme.primary,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(chipRadius),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? AppPalette.indigoDeep : Colors.white,
        indicatorColor: scheme.primary.withOpacity(0.20),
        elevation: 0,
        height: 68,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStatePropertyAll<TextStyle>(
          TextStyle(fontSize: 11, color: scheme.onSurface),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.onSurface.withOpacity(0.08),
        thickness: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(chipRadius),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStatePropertyAll<Color>(scheme.primary),
      ),
    );
  }
}
