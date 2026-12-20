import 'package:flutter/material.dart';

import 'tpq_tokens.dart';

ThemeData buildQalunaTheme() {
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: const ColorScheme.light(
      primary: TPQTokens.brandEmeraldDeep,
      onPrimary: Colors.white,
      secondary: TPQTokens.brandGoldFab,
      onSecondary: TPQTokens.textDark,
      tertiary: TPQTokens.brandGreenCta,
      surface: TPQTokens.surfaceScreen,
      onSurface: TPQTokens.textDark,
      error: TPQTokens.brandCoral,
      onError: Colors.white,
      outline: TPQTokens.borderCard,
    ),
    scaffoldBackgroundColor: TPQTokens.surfaceScreen,
  );

  return base.copyWith(
    appBarTheme: const AppBarTheme(
      backgroundColor: TPQTokens.brandEmeraldDeep,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: TextStyle(
        color: Colors.white,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: TPQTokens.surfaceCard,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(TPQTokens.radiusCard),
        side: const BorderSide(color: TPQTokens.borderCard, width: 1),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: TPQTokens.brandGreenCta,
        foregroundColor: Colors.white,
        minimumSize: const Size(
          TPQTokens.minTouchTarget,
          TPQTokens.minTouchTarget,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TPQTokens.radiusButton),
        ),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: TPQTokens.brandEmeraldDeep,
        minimumSize: const Size(
          TPQTokens.minTouchTarget,
          TPQTokens.minTouchTarget,
        ),
        side: const BorderSide(color: TPQTokens.borderCard, width: 1.2),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TPQTokens.radiusButton),
        ),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: TPQTokens.surfaceInput,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TPQTokens.radiusButton),
        borderSide: const BorderSide(color: TPQTokens.borderCard),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TPQTokens.radiusButton),
        borderSide: const BorderSide(color: TPQTokens.borderCard),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(TPQTokens.radiusButton),
        borderSide: const BorderSide(
          color: TPQTokens.brandEmeraldDeep,
          width: 1.8,
        ),
      ),
      labelStyle: const TextStyle(
        color: TPQTokens.textMuted,
        fontWeight: FontWeight.w600,
      ),
    ),
    textTheme: base.textTheme.apply(
      bodyColor: TPQTokens.textDark,
      displayColor: TPQTokens.textDark,
    ),
  );
}
