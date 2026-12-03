import 'package:flutter/material.dart';

enum AppTheme { neoBrutalism, sticker, dopamine, memphis }

const Color sarangSeed = Color(0xFF6B4328);
const Color sarangGold = Color(0xFFC9A227);

// Warna spesifik per tema
final Map<AppTheme, ColorScheme> _themeSchemes(Brightness brightness) {
  final seed = sarangSeed;
  return {
    AppTheme.neoBrutalism: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF212121),
      outlineVariant: const Color(0xFFB0B0B0),
      primary: const Color(0xFF6B4328),
    ),
    AppTheme.sticker: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: const Color(0xFFFFF0F5),
      onSurface: const Color(0xFF4A148C),
      outlineVariant: const Color(0xFFE0B0FF),
      primary: const Color(0xFFFF00FF),
    ),
    AppTheme.dopamine: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF000000),
      outlineVariant: const Color(0xFFFF69B4),
      primary: const Color(0xFFFF1493),
    ),
    AppTheme.memphis: ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    ).copyWith(
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF212121),
      outlineVariant: const Color(0xFFFFD700),
      primary: const Color(0xFFFF8C00),
    ),
  };
}

ThemeData buildTheme(AppTheme? theme, Brightness brightness) {
  final schemes = _themeSchemes(brightness);
  final scheme = theme != null ? schemes[theme]! : ColorScheme.fromSeed(seedColor: sarangSeed, brightness: brightness);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 1,
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    chipTheme: ChipThemeData(
      side: BorderSide(color: scheme.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
    ),
    inputDecorationTheme: const InputDecorationTheme(
      border: OutlineInputBorder(),
      isDense: true,
    ),
    listTileTheme: const ListTileThemeData(contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 4)),
  );
}