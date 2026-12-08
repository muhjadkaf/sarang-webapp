import 'package:flutter/material.dart';

/// Palet & tema untuk tampilan publik (bergaya platform donasi).
const Color kBlue = Color(0xFF0B65C2);
const Color kBlueDark = Color(0xFF083E78);
const Color kInk = Color(0xFF1B2430);
const Color kMuted = Color(0xFF64707D);
const Color kCanvas = Color(0xFFF4F7FB);
const Color kBorder = Color(0xFFE4E9F0);
const Color kAmber = Color(0xFFF2A71B);
const Color kGreen = Color(0xFF12855F);

ThemeData kitabisaTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: kBlue).copyWith(
    primary: kBlue,
    onPrimary: Colors.white,
    surface: Colors.white,
    onSurface: kInk,
    secondary: kGreen,
    error: const Color(0xFFC62828),
    outlineVariant: kBorder,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: kCanvas,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: kInk,
      elevation: 0,
      scrolledUnderElevation: 1,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: kBorder),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      side: const BorderSide(color: kBorder),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      labelStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: kBlue,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: kBlue,
        side: const BorderSide(color: kBlue),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: kBlue,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: const Color(0xFFF7F9FC),
      isDense: true,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: kBlue, width: 1.6),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: kBlue.withValues(alpha: 0.12),
      labelTextStyle: WidgetStateProperty.all(
        const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
      ),
      height: 66,
    ),
    dividerTheme: const DividerThemeData(color: kBorder, thickness: 1, space: 1),
  );
}

/// Format rupiah ringkas: `Rp 1.500.000`.
String rupiah(num value) {
  final rounded = value.round().toString();
  final formatted = rounded.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]}.',
  );
  return 'Rp $formatted';
}

/// Format angka ringkas untuk statistik: `Rp 1,2 jt`.
String rupiahShort(num value) {
  if (value >= 1000000000) return 'Rp ${(value / 1000000000).toStringAsFixed(1).replaceAll('.', ',')} M';
  if (value >= 1000000) return 'Rp ${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt';
  if (value >= 1000) return 'Rp ${(value / 1000).toStringAsFixed(0)} rb';
  return rupiah(value);
}
