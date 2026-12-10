import 'package:flutter/material.dart';

class AppColors {
  static const primary = Color.fromARGB(255, 255, 78, 149);
  static const primaryDark = Color(0xFFC22B66);
  static const bg = Color(0xFFFDF1F7);
  static const border = Color(0xFFF2D5E5);
  static const text = Color(0xFF2A1824);
  static const muted = Color(0xFF7C6371);
  static const ok = Color(0xFF1E8E5A);
  static const bad = Color(0xFFD6336C);
  static const badTint = Color(0xFFFDE3EC);
  static const maroonTint = Color(0xFFFCE8F1);
}

ThemeData buildTheme() => ThemeData(
  useMaterial3: true,
  scaffoldBackgroundColor: Colors.white,
  colorScheme: ColorScheme.fromSeed(seedColor: AppColors.primary),
  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.white,
    foregroundColor: AppColors.text,
    elevation: 0,
  ),
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary,
      side: BorderSide.none,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
);
