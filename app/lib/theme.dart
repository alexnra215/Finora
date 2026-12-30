import 'package:flutter/material.dart';

abstract final class FinoraColors {
  static const navy = Color(0xFF101B2B);
  static const gold = Color(0xFFD6B66D);
  static const ivory = Color(0xFFF4F0E7);
  static const slate = Color(0xFF64748B);

  static Color income(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF7BC8A4)
      : const Color(0xFF256B4C);

  static Color expense(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFE79A8F)
      : const Color(0xFFA63D33);
}

ThemeData finoraTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final surface = dark ? const Color(0xFF172437) : const Color(0xFFFFFDF8);
  final background = dark ? const Color(0xFF0B1320) : FinoraColors.ivory;
  // Emas dipakai sebagai aksen; teks di latar terang memakai navy agar terbaca.
  final scheme =
      ColorScheme.fromSeed(
        seedColor: FinoraColors.navy,
        brightness: brightness,
      ).copyWith(
        primary: dark ? FinoraColors.gold : FinoraColors.navy,
        onPrimary: dark ? FinoraColors.navy : FinoraColors.ivory,
        secondary: FinoraColors.gold,
        onSecondary: FinoraColors.navy,
        secondaryContainer: dark
            ? const Color(0xFF3A3424)
            : const Color(0xFFEFE2BF),
        onSecondaryContainer: dark ? FinoraColors.ivory : FinoraColors.navy,
        surface: surface,
        onSurface: dark ? FinoraColors.ivory : FinoraColors.navy,
        onSurfaceVariant: dark
            ? const Color(0xFFA9B5C7)
            : const Color(0xFF526176),
      );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: background,
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(backgroundColor: surface),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
