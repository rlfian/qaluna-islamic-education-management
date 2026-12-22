import 'package:flutter/material.dart';
import 'warna.dart';

const _font = 'Figtree';

ThemeData buildQalunaTheme([Warna w = Warna.terang]) {
  final base = ThemeData(
    useMaterial3: true,
    brightness: w.brightness,
    fontFamily: _font,
    colorScheme: (w.isDark ? const ColorScheme.dark() : const ColorScheme.light()).copyWith(
      primary: w.brand,
      onPrimary: w.paper,
      secondary: w.gold,
      onSecondary: const Color(0xFF16211C),
      surface: w.paper,
      onSurface: w.ink,
      onSurfaceVariant: w.sub,
      surfaceContainerHigh: w.paper,
      surfaceContainerLow: w.paper,
      surfaceContainer: w.paper,
      surfaceContainerHighest: w.wash,
      surfaceTint: Colors.transparent,
      error: w.danger,
      onError: w.paper,
      outline: w.ctl,
      outlineVariant: w.line,
      inverseSurface: w.ink,
      onInverseSurface: w.paper,
    ),
    scaffoldBackgroundColor: w.paper,
  );
  const label = TextStyle(fontFamily: _font, fontSize: 16, height: 1.2, fontWeight: FontWeight.w700);
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(12));
  OutlineInputBorder border(Color c, [double width = 1]) =>
      OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: c, width: width));
  bool on(Set<WidgetState> s, WidgetState x) => s.contains(x);
  // Keyboard focus is a ring outside the button, so it also shows on the brand fill.
  BorderSide focusRing() => BorderSide(color: w.ink, width: 2, strokeAlign: 3);

  return base.copyWith(
    extensions: [w],
    splashFactory: InkRipple.splashFactory,
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ButtonStyle(
        elevation: const WidgetStatePropertyAll(0),
        minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 16, vertical: 12)),
        textStyle: const WidgetStatePropertyAll(label),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.disabled)
            ? w.wash
            : on(s, WidgetState.pressed)
                ? w.ink
                : w.brand),
        foregroundColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.disabled) ? w.sub : w.paper),
        iconColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.disabled) ? w.sub : w.paper),
        side: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.focused) ? focusRing() : null),
        shape: WidgetStatePropertyAll(shape),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 52)),
        padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
        textStyle: const WidgetStatePropertyAll(label),
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        backgroundColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.pressed) ? w.wash : null),
        foregroundColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.disabled) ? w.sub : w.ink),
        iconColor: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.disabled) ? w.sub : w.ink),
        side: WidgetStateProperty.resolveWith((s) => on(s, WidgetState.focused)
            ? focusRing()
            : on(s, WidgetState.pressed)
                ? BorderSide(color: w.ink, width: 2)
                : BorderSide(color: on(s, WidgetState.disabled) ? w.line : w.ctl)),
        shape: WidgetStatePropertyAll(shape),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: w.brand,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        textStyle: label,
        shape: shape,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 16),
      border: border(w.ctl),
      enabledBorder: border(w.ctl),
      focusedBorder: border(w.brand, 2),
      errorBorder: border(w.danger, 2),
      focusedErrorBorder: border(w.danger, 2),
      hintStyle: TextStyle(color: w.sub, fontSize: 16),
      helperStyle: TextStyle(color: w.sub, fontSize: 16, height: 1.45),
      helperMaxLines: 4,
      errorStyle: TextStyle(color: w.danger, fontSize: 16, height: 1.45, fontWeight: FontWeight.w600),
      errorMaxLines: 4,
      labelStyle: TextStyle(color: w.sub, fontWeight: FontWeight.w600),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: w.paper,
      shape: shape,
      titleTextStyle: TextStyle(fontFamily: _font, color: w.ink, fontSize: 20, height: 1.3, fontWeight: FontWeight.w700),
      contentTextStyle: TextStyle(fontFamily: _font, color: w.ink, fontSize: 16, height: 1.45),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: w.paper,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(12))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: w.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: BorderSide(color: w.line)),
      textStyle: TextStyle(fontFamily: _font, color: w.ink, fontSize: 16),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: w.ink,
      elevation: 0,
      shape: shape,
      insetPadding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      contentTextStyle: TextStyle(fontFamily: _font, color: w.paper, fontSize: 16, height: 1.35),
      actionTextColor: w.isDark ? w.paper : w.gold,
    ),
    dividerTheme: DividerThemeData(color: w.line, space: 1, thickness: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: w.brand),
    textTheme: base.textTheme.apply(bodyColor: w.ink, displayColor: w.ink),
  );
}
