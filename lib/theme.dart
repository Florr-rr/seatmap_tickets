import 'package:flutter/material.dart';

/// Colours taken from the Figma-style prototype.
class AppColors {
  static const navy = Color(0xFF0B1530);
  static const blue = Color(0xFF0066D6);
  static const mint = Color(0xFF2ECC9A);
  static const coral = Color(0xFFFF5A5F);
  static const gold = Color(0xFFF5B83D);
  static const surface = Color(0xFFF5F7FB);
  static const muted = Color(0xFF5B6580);
  static const line = Color(0xFFE1E7F2);
  static const seatFree = Color(0xFFD6E4FA);
  static const seatTaken = Color(0xFFDDE2EC);
}

ThemeData buildTheme() {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(16),
    borderSide: const BorderSide(color: AppColors.line),
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.blue,
      primary: AppColors.blue,
    ),
    scaffoldBackgroundColor: AppColors.surface,
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.surface,
      foregroundColor: AppColors.navy,
      elevation: 0,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        color: AppColors.navy,
        fontSize: 20,
        fontWeight: FontWeight.w700,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      border: border,
      enabledBorder: border,
    ),
  );
}
