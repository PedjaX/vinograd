import 'package:flutter/material.dart';

/// Boje aplikacije. Jak kontrast da se čita na suncu.
class AppColors {
  static const background = Color(0xFFF4F2EC);
  static const surface = Color(0xFFFFFFFF);
  static const ink = Color(0xFF1A1D18);
  static const muted = Color(0xFF545B50);
  static const divider = Color(0xFFE6E2D8);
  static const outline = Color(0xFFD9D4C7);
  static const chip = Color(0xFFEDEAE1);
  static const primary = Color(0xFF2E5E3A);
  static const primaryLight = Color(0xFF7FB08A);
  static const primarySoft = Color(0xFFE2F0E1);
  static const alarm = Color(0xFFB3321F);
  static const mapFill = Color(0xFFDCE6D3);
  static const mapBorder = Color(0xFF9DB894);

  static const highBg = Color(0xFFFBE3DC);
  static const highFg = Color(0xFFA3261A);
  static const mediumBg = Color(0xFFFCEFD3);
  static const mediumFg = Color(0xFF7A4A00);
  static const lowBg = Color(0xFFE2F0E1);
  static const lowFg = Color(0xFF1F6B33);
}

/// Najmanja visina dugmeta: dovoljno za rad u rukavicama.
const double kTouch = 56;

const String kFont = 'Atkinson Hyperlegible Next';

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    primary: AppColors.primary,
    onPrimary: Colors.white,
    surface: AppColors.background,
    onSurface: AppColors.ink,
    error: AppColors.alarm,
  );
  const text = TextTheme(
    headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink, height: 1.15),
    titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink),
    titleMedium: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: AppColors.ink),
    bodyLarge: TextStyle(fontSize: 18, color: AppColors.ink, height: 1.35),
    bodyMedium: TextStyle(fontSize: 16, color: AppColors.ink, height: 1.35),
    labelLarge: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.muted),
  );
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: kFont,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: text,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      foregroundColor: AppColors.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      toolbarHeight: 72,
      titleTextStyle: TextStyle(fontFamily: kFont, fontSize: 28, fontWeight: FontWeight.w800, color: AppColors.ink),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(kTouch, 64),
        shape: buttonShape,
        textStyle: const TextStyle(fontFamily: kFont, fontSize: 21, fontWeight: FontWeight.w800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(kTouch, kTouch),
        shape: buttonShape,
        foregroundColor: AppColors.ink,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.outline, width: 2),
        textStyle: const TextStyle(fontFamily: kFont, fontSize: 19, fontWeight: FontWeight.w700),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 80,
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.primarySoft,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontFamily: kFont,
            fontSize: 14,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w800 : FontWeight.w700,
            color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
          )),
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            size: 28,
            color: s.contains(WidgetState.selected) ? AppColors.primary : AppColors.muted,
          )),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      contentTextStyle: TextStyle(fontFamily: kFont, fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
    ),
  );
}
